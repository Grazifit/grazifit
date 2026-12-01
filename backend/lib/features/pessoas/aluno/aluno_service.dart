import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/erros/codigo_erro.dart';

import '../../../database/database.dart' show AlunoData, EnderecoData;
import '../../../shared/autorizacao/identidade.dart';
import '../../auth/validacoes.dart';
import '../../../shared/erros/aluno_exception.dart';
import '../../vinculos/vinculo_service.dart';
import 'aluno_repository.dart';

class AlunoService {
  final AlunoRepository _repository;

  /// Gera o hash da senha. Injetado na composicao (`bin/server.dart`),
  /// como no `AdminService`.
  final String Function(String senha) hash;

  /// Nome do professor com vinculo ativo na listagem do admin.
  final VinculoService? _vinculos;

  AlunoService(this._repository, {required this.hash, this._vinculos});

  /// [endereco] chega validado pelo controller e e gravado na mesma
  /// transacao do aluno.
  Future<AlunoData> criar({
    required Identidade identidade,
    required String cpf,
    required String senha,
    required String nome,
    required DateTime dataNascimento,
    required String telefone,
    required String email,
    int? idAdminCriador,
    EnderecoDto? endereco,
  }) async {
    exigirAdmin(identidade);

    final cpfNormalizado = cpf.replaceAll(RegExp(r'[^0-9]'), '');
    final emailNormalizado = email.trim().toLowerCase();

    if (!Validacoes.cpfValido(cpfNormalizado)) {
      throw const AlunoValidationException(
        CodigoErro.cpfInvalido,
        campo: 'cpf',
      );
    }

    if (!Validacoes.emailValido(emailNormalizado)) {
      throw const AlunoValidationException(
        CodigoErro.emailInvalido,
        campo: 'email',
      );
    }

    if (!_anteriorAHoje(dataNascimento)) {
      throw const AlunoValidationException(
        CodigoErro.dataNascimentoInvalida,
        campo: 'data_nascimento',
      );
    }

    if (await _repository.cpfEmUso(cpfNormalizado)) {
      throw const AlunoConflictException(CodigoErro.cpfEmUso, campo: 'cpf');
    }

    if (await _repository.emailEmUso(emailNormalizado)) {
      throw const AlunoConflictException(CodigoErro.emailEmUso, campo: 'email');
    }

    return _repository.create(
      cpf: cpfNormalizado,
      senhaHash: hash(senha),
      nome: nome.trim(),
      dataNascimento: dataNascimento,
      telefone: telefone.trim(),
      email: emailNormalizado,
      idAdminCriador: idAdminCriador,
      endereco: endereco,
    );
  }

  /// Espelha `ck_aluno_nascimento` — `data_nascimento < CURRENT_DATE`.
  ///
  /// Compara so a parte de data: a coluna e `DATE`, e a hora do
  /// `DateTime` recebido nao participa da constraint. Nascer hoje nao
  /// passa, porque o CHECK e `<` e nao `<=`.
  ///
  /// Divergencia conhecida: `CURRENT_DATE` e o "hoje" do fuso do servidor
  /// PostgreSQL e `DateTime.now()` e o do processo Dart.
  bool _anteriorAHoje(DateTime data) {
    final agora = DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final nascimento = DateTime(data.year, data.month, data.day);

    return nascimento.isBefore(hoje);
  }

  /// Id que nunca existe: nao precisa ir ao banco.
  static void _exigirIdPossivel(int idAluno) {
    if (idAluno <= 0) {
      throw const AlunoNotFoundException();
    }
  }

  Future<AlunoData> buscarAlunoPorId(
    int idAluno, {
    required Identidade identidade,
  }) async {
    exigirAdminOuDono(identidade, idAluno);
    _exigirIdPossivel(idAluno);

    final aluno = await _repository.buscarAlunoPorId(idAluno);
    if (aluno == null) {
      throw const AlunoNotFoundException();
    }
    return aluno;
  }

  /// Aluno e endereco ligado a ele, para o perfil do proprio aluno. Sem
  /// `id_endereco`, o endereco e `null` e o banco nao e consultado.
  Future<({AlunoData aluno, EnderecoData? endereco})> buscarPerfilProprio(
    int idAluno, {
    required Identidade identidade,
  }) async {
    final aluno = await buscarAlunoPorId(idAluno, identidade: identidade);
    return (aluno: aluno, endereco: await _enderecoDe(aluno));
  }

  /// Cadastro lido pelo admin: aluno e endereco ligado a ele.
  Future<({AlunoData aluno, EnderecoData? endereco})> buscarCadastro(
    int idAluno, {
    required Identidade identidade,
  }) async {
    exigirAdmin(identidade);
    final aluno = await buscarAlunoPorId(idAluno, identidade: identidade);
    return (aluno: aluno, endereco: await _enderecoDe(aluno));
  }

  Future<EnderecoData?> _enderecoDe(AlunoData aluno) {
    final idEndereco = aluno.idEndereco;
    return idEndereco == null
        ? Future.value(null)
        : _repository.buscarEndereco(idEndereco);
  }

  /// `limit`, `offset` e `ativo` chegam ja validados pelo controller. Nulo
  /// em `ativo` lista todos; a mesma situacao vale para itens e total.
  /// `professores`: nome do professor com vinculo ativo, por `id_aluno`.
  Future<({List<AlunoData> itens, int total, Map<int, String> professores})>
  buscarAlunos({
    required Identidade identidade,
    required int limit,
    required int offset,
    bool? ativo,
  }) async {
    exigirAdmin(identidade);
    final itens = await _repository.buscarAlunos(
      limit: limit,
      offset: offset,
      ativo: ativo,
    );
    final total = await _repository.countAlunos(ativo: ativo);
    final professores =
        await _vinculos?.professorAtivoPorAluno(
          itens.map((a) => a.idAluno).toList(),
        ) ??
        const <int, String>{};
    return (itens: itens, total: total, professores: professores);
  }

  /// Admin edita nome, telefone, e-mail, CPF, nascimento e endereco. O
  /// proprio aluno edita telefone, endereco e saude; saude so do proprio
  /// aluno. Campo nulo fica como esta; saude `''` limpa o campo.
  /// [removerEndereco] desliga e apaga o endereco do aluno (admin ou dono);
  /// nunca vem junto de [endereco].
  ///
  /// A forma (tamanho, presenca) ja foi conferida pelo controller; aqui
  /// fica a regra: existencia, formato de CPF e e-mail, nascimento anterior
  /// a hoje e unicidade. A existencia vem primeiro, para que id inexistente
  /// seja sempre 404.
  Future<AlunoData> atualizar(
    int idAluno, {
    required Identidade identidade,
    String? nome,
    String? telefone,
    String? email,
    String? cpf,
    DateTime? dataNascimento,
    EnderecoDto? endereco,
    bool removerEndereco = false,
    String? restricaoMedica,
    String? observacaoSaude,
  }) async {
    exigirAdminOuDono(identidade, idAluno);
    _exigirIdPossivel(idAluno);
    if (identidade.papel != Papel.admin &&
        (nome != null ||
            email != null ||
            cpf != null ||
            dataNascimento != null)) {
      throw const AcessoNegado();
    }
    if (identidade.papel == Papel.admin &&
        (restricaoMedica != null || observacaoSaude != null)) {
      throw const AcessoNegado();
    }
    if (await _repository.buscarAlunoPorId(idAluno) == null) {
      throw const AlunoNotFoundException();
    }

    final cpfNormalizado = cpf?.replaceAll(RegExp(r'[^0-9]'), '');
    final emailNormalizado = email?.trim().toLowerCase();

    if (cpfNormalizado != null && !Validacoes.cpfValido(cpfNormalizado)) {
      throw const AlunoValidationException(
        CodigoErro.cpfInvalido,
        campo: 'cpf',
      );
    }

    if (emailNormalizado != null && !Validacoes.emailValido(emailNormalizado)) {
      throw const AlunoValidationException(
        CodigoErro.emailInvalido,
        campo: 'email',
      );
    }

    if (dataNascimento != null && !_anteriorAHoje(dataNascimento)) {
      throw const AlunoValidationException(
        CodigoErro.dataNascimentoInvalida,
        campo: 'data_nascimento',
      );
    }

    if (cpfNormalizado != null &&
        await _repository.cpfEmUso(cpfNormalizado, excetoIdAluno: idAluno)) {
      throw const AlunoConflictException(CodigoErro.cpfEmUso, campo: 'cpf');
    }

    if (emailNormalizado != null &&
        await _repository.emailEmUso(
          emailNormalizado,
          excetoIdAluno: idAluno,
        )) {
      throw const AlunoConflictException(CodigoErro.emailEmUso, campo: 'email');
    }

    final aluno = await _repository.atualizar(
      idAluno,
      nome: nome?.trim(),
      telefone: telefone?.trim(),
      email: emailNormalizado,
      cpf: cpfNormalizado,
      dataNascimento: dataNascimento,
      endereco: endereco,
      removerEndereco: removerEndereco,
      restricaoMedica: restricaoMedica,
      observacaoSaude: observacaoSaude,
    );
    if (aluno == null) {
      throw const AlunoNotFoundException();
    }
    return aluno;
  }

  /// Troca a senha do aluno pelo hash do cadastro. A senha chega validada
  /// pelo controller e nao e devolvida nem registrada.
  Future<void> redefinirSenha(
    int idAluno, {
    required Identidade identidade,
    required String senha,
  }) async {
    exigirAdmin(identidade);
    _exigirIdPossivel(idAluno);
    if (!await _repository.atualizarSenha(idAluno, senhaHash: hash(senha))) {
      throw const AlunoNotFoundException();
    }
  }

  /// `false` inativa e preserva o historico; `true` reativa.
  Future<void> alterarStatus(
    int idAluno, {
    required Identidade identidade,
    required bool status,
  }) async {
    exigirAdmin(identidade);
    _exigirIdPossivel(idAluno);
    if (!await _repository.alterarStatus(idAluno, status: status)) {
      throw const AlunoNotFoundException();
    }
  }

  /// Exclusao real. Aluno com historico: o banco recusa e o controller
  /// responde `REGISTRO_EM_USO` — a alternativa e [alterarStatus].
  Future<void> excluir(int idAluno, {required Identidade identidade}) async {
    exigirAdmin(identidade);
    _exigirIdPossivel(idAluno);
    if (!await _repository.excluir(idAluno)) {
      throw const AlunoNotFoundException();
    }
  }

  /// Admin, ou aluno com o proprio id. Os demais recebem [AcessoNegado].
  static void exigirAdminOuDono(Identidade identidade, int idAluno) {
    final admin = identidade.papel == Papel.admin;
    final dono = identidade.papel == Papel.aluno && identidade.id == idAluno;
    if (!admin && !dono) throw const AcessoNegado();
  }
}
