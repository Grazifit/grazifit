import 'package:drift_postgres/drift_postgres.dart' show PgDate;
import 'package:grazifit_backend/database/database.dart';
import 'package:grazifit_backend/shared/erros/aluno_exception.dart';
import 'package:grazifit_backend/features/pessoas/aluno/aluno_repository.dart';
import 'package:grazifit_backend/features/pessoas/aluno/aluno_service.dart';
import 'package:grazifit_backend/features/vinculos/vinculo_service.dart';
import 'package:grazifit_backend/shared/autorizacao/identidade.dart';
import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:test/test.dart';

class _VinculosFalso implements VinculoService {
  _VinculosFalso(this.nomes);
  final Map<int, String> nomes;
  List<int>? idsPedidos;

  @override
  Future<Map<int, String>> professorAtivoPorAluno(List<int> idsAluno) async {
    idsPedidos = idsAluno;
    return {
      for (final id in idsAluno)
        if (nomes.containsKey(id)) id: nomes[id]!,
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('nao usado neste teste');
}

class _RepositorioFalso implements AlunoRepository {
  bool cpfJaExiste;
  bool emailJaExiste;

  /// O que o service passou para `create`, para inspecao depois.
  Map<String, Object?>? recebido;

  _RepositorioFalso({this.cpfJaExiste = false, this.emailJaExiste = false});

  /// O `excetoIdAluno` que o service passou na ultima checagem de CPF.
  int? cpfChecadoExceto;

  @override
  Future<bool> cpfEmUso(String cpf, {int? excetoIdAluno}) async {
    cpfChecadoExceto = excetoIdAluno;
    return cpfJaExiste;
  }

  @override
  Future<bool> emailEmUso(String email, {int? excetoIdAluno}) async {
    emailChecadoExceto = excetoIdAluno;
    return emailJaExiste;
  }

  @override
  Future<AlunoData> create({
    required String cpf,
    required String senhaHash,
    required String nome,
    required DateTime dataNascimento,
    required String telefone,
    required String email,
    int? idAdminCriador,
    EnderecoDto? endereco,
  }) async {
    recebido = {
      'cpf': cpf,
      'senhaHash': senhaHash,
      'nome': nome,
      'telefone': telefone,
      'email': email,
      'idAdminCriador': idAdminCriador,
      'endereco': endereco,
    };

    return AlunoData(
      idAluno: 1,
      cpf: cpf,
      senhaHash: senhaHash,
      nome: nome,
      dataNascimento: PgDate.fromDateTime(dataNascimento),
      telefone: telefone,
      email: email,
      status: true,
      dataCadastro: PgDate.fromDateTime(DateTime.now()),
    );
  }

  /// Alunos que o banco falso "possui", por id.
  final Map<int, AlunoData> existentes = {};

  /// Quantas vezes a busca por id chegou ao repositorio.
  int buscasPorId = 0;

  @override
  Future<AlunoData?> buscarAlunoPorId(int idAluno) async {
    buscasPorId++;
    return existentes[idAluno];
  }

  /// Enderecos que o banco falso "possui", por id.
  final Map<int, EnderecoData> enderecos = {};

  /// Quantas vezes a busca de endereco chegou ao repositorio.
  int buscasDeEndereco = 0;

  @override
  Future<EnderecoData?> buscarEndereco(int idEndereco) async {
    buscasDeEndereco++;
    return enderecos[idEndereco];
  }

  @override
  Future<List<AlunoData>> buscarAlunos({
    required int limit,
    required int offset,
    bool? ativo,
  }) async => _filtrados(ativo).skip(offset).take(limit).toList();

  @override
  Future<int> countAlunos({bool? ativo}) async => _filtrados(ativo).length;

  List<AlunoData> _filtrados(bool? ativo) => existentes.values
      .where((a) => ativo == null || a.status == ativo)
      .toList();

  /// O `excetoIdAluno` que o service passou na ultima checagem de e-mail.
  int? emailChecadoExceto;

  /// O que o service passou para `atualizar`, para inspecao depois.
  Map<String, Object?>? atualizacaoRecebida;

  /// O endereco que o service passou para `atualizar`.
  EnderecoDto? enderecoRecebido;

  /// Pedido de remocao do endereco que o service passou para `atualizar`.
  bool? removerEnderecoRecebido;

  /// Saude que o service passou para `atualizar`; nulo = nao veio.
  String? restricaoRecebida;
  String? observacaoRecebida;

  /// CPF e nascimento que o service passou para `atualizar`.
  String? cpfRecebido;
  DateTime? nascimentoRecebido;

  @override
  Future<AlunoData?> atualizar(
    int idAluno, {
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
    atualizacaoRecebida = {'nome': nome, 'telefone': telefone, 'email': email};
    cpfRecebido = cpf;
    nascimentoRecebido = dataNascimento;
    enderecoRecebido = endereco;
    removerEnderecoRecebido = removerEndereco;
    restricaoRecebida = restricaoMedica;
    observacaoRecebida = observacaoSaude;
    final atual = existentes[idAluno];
    if (atual == null) return null;
    return existentes[idAluno] = atual.copyWith(
      nome: nome ?? atual.nome,
      telefone: telefone ?? atual.telefone,
      email: email ?? atual.email,
    );
  }

  @override
  Future<bool> alterarStatus(int idAluno, {required bool status}) async {
    final atual = existentes[idAluno];
    if (atual == null) return false;
    existentes[idAluno] = atual.copyWith(status: status);
    return true;
  }

  @override
  Future<bool> excluir(int idAluno) async => existentes.remove(idAluno) != null;

  /// O hash que o service passou para `atualizarSenha`, ou nulo.
  String? senhaHashRecebida;

  @override
  Future<bool> atualizarSenha(int idAluno, {required String senhaHash}) async {
    senhaHashRecebida = senhaHash;
    final atual = existentes[idAluno];
    if (atual == null) return false;
    existentes[idAluno] = atual.copyWith(senhaHash: senhaHash);
    return true;
  }
}

AlunoData _alunoExistente(int idAluno) => AlunoData(
  idAluno: idAluno,
  cpf: cpfValido,
  senhaHash: 'hash',
  nome: 'Aluno $idAluno',
  dataNascimento: PgDate.fromDateTime(DateTime(1995, 3, 20)),
  telefone: '11999998888',
  email: 'aluno$idAluno@exemplo.com',
  status: true,
  dataCadastro: PgDate.fromDateTime(DateTime.now()),
);

/// Variante que so registra se alguma consulta de unicidade aconteceu.
class _ContaConsultas extends _RepositorioFalso {
  final void Function() aoConsultar;

  _ContaConsultas(this.aoConsultar);

  @override
  Future<bool> cpfEmUso(String cpf, {int? excetoIdAluno}) async {
    aoConsultar();
    return false;
  }

  @override
  Future<bool> emailEmUso(String email, {int? excetoIdAluno}) async {
    aoConsultar();
    return false;
  }
}

/// CPFs validos pelo digito verificador, para nao esbarrar em `Validacoes`
/// quando o alvo do teste e outra coisa.
const cpfValido = '52998224725';
const outroCpfValido = '11144477735';
const identidadeAdmin = Identidade(id: 1, papel: Papel.admin);

Future<AlunoData> _criar(
  AlunoService service, {
  String cpf = cpfValido,
  String senha = 'senhaboa1',
  String nome = 'Fulano de Tal',
  DateTime? dataNascimento,
  String telefone = '11999998888',
  String email = 'fulano@exemplo.com',
}) {
  return service.criar(
    identidade: identidadeAdmin,
    cpf: cpf,
    senha: senha,
    nome: nome,
    dataNascimento: dataNascimento ?? DateTime(1995, 3, 20),
    telefone: telefone,
    email: email,
  );
}

/// Hash falso: preserva o formato de cinco campos de `hashPassword`, sem
/// pagar Argon2 nem depender do `.env`. O que estes testes verificam e que
/// o service **nao entrega a senha em claro** ao repository, nao a forca do
/// algoritmo — essa e responsabilidade de `criptografia.dart` e do seu
/// proprio teste.
EnderecoData _enderecoFalso() => EnderecoData(
  idEndereco: 3,
  rua: 'Rua das Flores',
  numero: '10',
  complemento: null,
  bairro: 'Centro',
  cidade: 'Cascavel',
  uf: 'PR',
  cep: '85800000',
  pais: 'Brasil',
);

AlunoData _alunoComIdEndereco(int idAluno, int? idEndereco) => AlunoData(
  idAluno: idAluno,
  idEndereco: idEndereco,
  cpf: cpfValido,
  senhaHash: 'hash',
  nome: 'Aluno $idAluno',
  dataNascimento: PgDate.fromDateTime(DateTime(1995, 3, 20)),
  telefone: '11999998888',
  email: 'aluno$idAluno@exemplo.com',
  status: true,
  dataCadastro: PgDate.fromDateTime(DateTime.now()),
);

String _hashFalso(String senha) => '3:16:1:c2FsdA==:${senha.hashCode}';

/// Casa a excecao pelo **codigo e campo** — nunca pela mensagem, que e
/// justamente o que o tradutor de erros tira do caminho.
Matcher _recusa<T extends AlunoException>(CodigoErro codigo, String campo) {
  return throwsA(
    isA<T>()
        .having((e) => e.codigo, 'codigo', codigo)
        .having((e) => e.campo, 'campo', campo),
  );
}

void main() {
  group('AlunoService — matriz de autorizacao', () {
    const admin = Identidade(id: 10, papel: Papel.admin);
    const alunoDono = Identidade(id: 7, papel: Papel.aluno);
    const outroAluno = Identidade(id: 8, papel: Papel.aluno);
    const professor = Identidade(id: 9, papel: Papel.professor);

    test('aluno acessa e atualiza somente o proprio cadastro', () async {
      final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);
      final service = AlunoService(repo, hash: _hashFalso);

      expect(
        (await service.buscarAlunoPorId(7, identidade: alunoDono)).idAluno,
        7,
      );
      expect(
        (await service.atualizar(
          7,
          identidade: alunoDono,
          telefone: '11911112222',
        )).telefone,
        '11911112222',
      );
    });

    for (final identidade in [outroAluno, professor]) {
      test(
        '${identidade.papel.name} recebe acesso negado antes da busca',
        () async {
          final repo = _RepositorioFalso();
          final service = AlunoService(repo, hash: _hashFalso);

          await expectLater(
            () => service.buscarAlunoPorId(0, identidade: identidade),
            throwsA(isA<AcessoNegado>()),
          );
          await expectLater(
            () => service.atualizar(0, identidade: identidade, nome: 'X'),
            throwsA(isA<AcessoNegado>()),
          );
          expect(repo.buscasPorId, 0);
        },
      );
    }

    for (final identidade in [alunoDono, professor]) {
      test(
        '${identidade.papel.name} nao lista, altera status nem exclui',
        () async {
          final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);
          final service = AlunoService(repo, hash: _hashFalso);

          await expectLater(
            () => service.buscarAlunos(
              identidade: identidade,
              limit: 20,
              offset: 0,
            ),
            throwsA(isA<AcessoNegado>()),
          );
          await expectLater(
            () =>
                service.alterarStatus(0, identidade: identidade, status: false),
            throwsA(isA<AcessoNegado>()),
          );
          await expectLater(
            () => service.excluir(0, identidade: identidade),
            throwsA(isA<AcessoNegado>()),
          );
          expect(repo.buscasPorId, 0);
          expect(repo.existentes, contains(7));
        },
      );
    }

    test('admin preserva acesso completo', () async {
      final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);
      final service = AlunoService(repo, hash: _hashFalso);

      expect((await service.buscarAlunoPorId(7, identidade: admin)).idAluno, 7);
      expect(
        (await service.buscarAlunos(
          identidade: admin,
          limit: 20,
          offset: 0,
        )).total,
        1,
      );
      await service.alterarStatus(7, identidade: admin, status: false);
      await service.excluir(7, identidade: admin);
      expect(repo.existentes, isEmpty);
    });
  });

  test('somente admin pode cadastrar aluno', () async {
    final repo = _RepositorioFalso();
    final service = AlunoService(repo, hash: _hashFalso);

    await expectLater(
      () => service.criar(
        identidade: const Identidade(id: 2, papel: Papel.professor),
        cpf: cpfValido,
        senha: 'senhaboa1',
        nome: 'Fulano de Tal',
        dataNascimento: DateTime(1995, 3, 20),
        telefone: '11999998888',
        email: 'fulano@exemplo.com',
      ),
      throwsA(isA<AcessoNegado>()),
    );
    expect(repo.recebido, isNull);
  });

  group('AlunoService.criar — recusa antes de tocar o banco', () {
    test('CPF com digito verificador errado', () {
      final repo = _RepositorioFalso();

      expect(
        () => _criar(AlunoService(repo, hash: _hashFalso), cpf: '11111111111'),
        _recusa<AlunoValidationException>(CodigoErro.cpfInvalido, 'cpf'),
      );
    });

    test('e-mail fora de formato', () {
      final repo = _RepositorioFalso();

      expect(
        () => _criar(
          AlunoService(repo, hash: _hashFalso),
          email: 'fulano@@exemplo',
        ),
        _recusa<AlunoValidationException>(CodigoErro.emailInvalido, 'email'),
      );
    });

    test('nascer hoje nao passa: o CHECK e estrito, nao inclusivo', () {
      final repo = _RepositorioFalso();

      expect(
        () => _criar(
          AlunoService(repo, hash: _hashFalso),
          dataNascimento: DateTime.now(),
        ),
        _recusa<AlunoValidationException>(
          CodigoErro.dataNascimentoInvalida,
          'data_nascimento',
        ),
      );
    });

    test('data de nascimento no futuro', () {
      final repo = _RepositorioFalso();

      expect(
        () => _criar(
          AlunoService(repo, hash: _hashFalso),
          dataNascimento: DateTime.now().add(const Duration(days: 1)),
        ),
        _recusa<AlunoValidationException>(
          CodigoErro.dataNascimentoInvalida,
          'data_nascimento',
        ),
      );
    });

    test('formato antes da unicidade: nao consulta o banco a toa', () async {
      var consultou = false;
      final repo = _ContaConsultas(() => consultou = true);

      await expectLater(
        () => _criar(AlunoService(repo, hash: _hashFalso), cpf: '11111111111'),
        throwsA(isA<AlunoValidationException>()),
      );
      expect(consultou, isFalse);
    });
  });

  group('AlunoService.criar — conflito', () {
    test('CPF ja cadastrado', () {
      final repo = _RepositorioFalso(cpfJaExiste: true);

      expect(
        () => _criar(AlunoService(repo, hash: _hashFalso)),
        _recusa<AlunoConflictException>(CodigoErro.cpfEmUso, 'cpf'),
      );
    });

    test('e-mail ja cadastrado, inclusive o de um admin', () {
      final repo = _RepositorioFalso(emailJaExiste: true);

      expect(
        () => _criar(AlunoService(repo, hash: _hashFalso)),
        _recusa<AlunoConflictException>(CodigoErro.emailEmUso, 'email'),
      );
    });

    test('nada e gravado quando ha conflito', () async {
      final repo = _RepositorioFalso(emailJaExiste: true);

      await expectLater(
        () => _criar(AlunoService(repo, hash: _hashFalso)),
        throwsA(isA<AlunoConflictException>()),
      );
      expect(repo.recebido, isNull);
    });
  });

  group('AlunoService.criar — normalizacao', () {
    test('CPF mascarado chega ao repository so com digitos', () async {
      final repo = _RepositorioFalso();

      await _criar(AlunoService(repo, hash: _hashFalso), cpf: '529.982.247-25');

      expect(repo.recebido!['cpf'], cpfValido);
    });

    test('e-mail minusculo e sem espaco; nome e telefone aparados', () async {
      final repo = _RepositorioFalso();

      await _criar(
        AlunoService(repo, hash: _hashFalso),
        email: '  Fulano@Exemplo.COM  ',
        nome: '  Fulano de Tal  ',
        telefone: '  11999998888  ',
      );

      expect(repo.recebido!['email'], 'fulano@exemplo.com');
      expect(repo.recebido!['nome'], 'Fulano de Tal');
      expect(repo.recebido!['telefone'], '11999998888');
    });

    test('a senha nunca chega ao repository em claro', () async {
      final repo = _RepositorioFalso();

      await _criar(AlunoService(repo, hash: _hashFalso), senha: 'senhaboa1');

      final hash = repo.recebido!['senhaHash'] as String;
      expect(hash, isNot(contains('senhaboa1')));
      // Formato de `hashPassword`: iteracoes:memoria:lanes:salt:hash
      expect(hash.split(':'), hasLength(5));
    });

    test('endereco chega intacto ao repository', () async {
      final repo = _RepositorioFalso();
      const endereco = EnderecoDto(
        rua: 'Rua das Flores',
        numero: '100',
        bairro: 'Centro',
        cidade: 'Cascavel',
        uf: 'PR',
        cep: '85800000',
      );

      await AlunoService(repo, hash: _hashFalso).criar(
        identidade: identidadeAdmin,
        cpf: cpfValido,
        senha: 'senhaboa1',
        nome: 'Fulano de Tal',
        dataNascimento: DateTime(1995, 3, 20),
        telefone: '11999998888',
        email: 'fulano@exemplo.com',
        endereco: endereco,
      );

      expect(repo.recebido!['endereco'], same(endereco));
    });

    test('sem endereco o repository recebe null', () async {
      final repo = _RepositorioFalso();

      await _criar(AlunoService(repo, hash: _hashFalso));

      expect(repo.recebido!['endereco'], isNull);
    });
  });

  group('AlunoService.buscarAlunos', () {
    test('devolve a pagina pedida e o total da colecao', () async {
      final repo = _RepositorioFalso();
      for (var id = 1; id <= 5; id++) {
        repo.existentes[id] = _alunoExistente(id);
      }

      final pagina = await AlunoService(
        repo,
        hash: _hashFalso,
      ).buscarAlunos(identidade: identidadeAdmin, limit: 2, offset: 2);

      expect(pagina.itens.map((a) => a.idAluno), [3, 4]);
      expect(pagina.total, 5);
    });

    test('offset alem do fim devolve pagina vazia, total intacto', () async {
      final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);

      final pagina = await AlunoService(
        repo,
        hash: _hashFalso,
      ).buscarAlunos(identidade: identidadeAdmin, limit: 20, offset: 40);

      expect(pagina.itens, isEmpty);
      expect(pagina.total, 1);
    });

    test('filtro de situacao vale para itens e total', () async {
      final repo = _RepositorioFalso();
      for (var id = 1; id <= 4; id++) {
        repo.existentes[id] = id.isEven
            ? _alunoExistente(id).copyWith(status: false)
            : _alunoExistente(id);
      }

      final pagina = await AlunoService(repo, hash: _hashFalso).buscarAlunos(
        identidade: identidadeAdmin,
        limit: 1,
        offset: 1,
        ativo: true,
      );

      expect(pagina.itens.map((a) => a.idAluno), [3]);
      expect(pagina.total, 2);
    });

    test(
      'professor do vinculo ativo vem so para os alunos da pagina',
      () async {
        final repo = _RepositorioFalso();
        for (var id = 1; id <= 3; id++) {
          repo.existentes[id] = _alunoExistente(id);
        }
        final vinculos = _VinculosFalso({1: 'Ana', 3: 'Bia'});

        final pagina = await AlunoService(
          repo,
          hash: _hashFalso,
          vinculos: vinculos,
        ).buscarAlunos(identidade: identidadeAdmin, limit: 2, offset: 0);

        expect(vinculos.idsPedidos, [1, 2]);
        expect(pagina.professores, {1: 'Ana'});
      },
    );
  });

  group('AlunoService.buscarAlunoPorId', () {
    final naoEncontrado = throwsA(
      isA<AlunoNotFoundException>().having(
        (e) => e.codigo,
        'codigo',
        CodigoErro.registroNaoEncontrado,
      ),
    );

    test('devolve o aluno quando ele existe', () async {
      final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);

      final aluno = await AlunoService(
        repo,
        hash: _hashFalso,
      ).buscarAlunoPorId(7, identidade: identidadeAdmin);

      expect(aluno.idAluno, 7);
    });

    test('repositorio devolve null -> REGISTRO_NAO_ENCONTRADO', () {
      final repo = _RepositorioFalso();

      expect(
        () => AlunoService(
          repo,
          hash: _hashFalso,
        ).buscarAlunoPorId(99, identidade: identidadeAdmin),
        naoEncontrado,
      );
    });

    for (final idImpossivel in const [0, -1]) {
      test('id $idImpossivel nem chega ao repositorio', () async {
        final repo = _RepositorioFalso();

        await expectLater(
          () => AlunoService(
            repo,
            hash: _hashFalso,
          ).buscarAlunoPorId(idImpossivel, identidade: identidadeAdmin),
          naoEncontrado,
        );
        expect(repo.buscasPorId, 0);
      });
    }
  });

  group('AlunoService.atualizar', () {
    test('altera so o que veio e normaliza o e-mail', () async {
      final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);

      final aluno = await AlunoService(
        repo,
        hash: _hashFalso,
      ).atualizar(1, identidade: identidadeAdmin, email: '  Novo@Exemplo.COM ');

      expect(aluno.email, 'novo@exemplo.com');
      expect(aluno.nome, 'Aluno 1', reason: 'nome nao veio, nao muda');
      expect(repo.atualizacaoRecebida, {
        'nome': null,
        'telefone': null,
        'email': 'novo@exemplo.com',
      });
    });

    test('tira os espacos das pontas de nome e telefone', () async {
      final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);

      await AlunoService(repo, hash: _hashFalso).atualizar(
        1,
        identidade: identidadeAdmin,
        nome: '  Novo Nome  ',
        telefone: ' 11911112222 ',
      );

      expect(repo.atualizacaoRecebida, {
        'nome': 'Novo Nome',
        'telefone': '11911112222',
        'email': null,
      });
    });

    test('id inexistente e 404 mesmo com e-mail de outra pessoa', () async {
      // Existencia antes da unicidade: senao viria 409 EMAIL_EM_USO.
      final repo = _RepositorioFalso(emailJaExiste: true);

      await expectLater(
        () => AlunoService(repo, hash: _hashFalso).atualizar(
          99,
          identidade: identidadeAdmin,
          email: 'outro@exemplo.com',
        ),
        throwsA(isA<AlunoNotFoundException>()),
      );
    });

    test('checa unicidade do e-mail excluindo o proprio aluno', () async {
      final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);

      await AlunoService(
        repo,
        hash: _hashFalso,
      ).atualizar(1, identidade: identidadeAdmin, email: 'aluno1@exemplo.com');

      expect(repo.emailChecadoExceto, 1);
    });

    test('e-mail de outra pessoa -> EMAIL_EM_USO, sem gravar', () async {
      final repo = _RepositorioFalso(emailJaExiste: true)
        ..existentes[1] = _alunoExistente(1);

      await expectLater(
        () => AlunoService(
          repo,
          hash: _hashFalso,
        ).atualizar(1, identidade: identidadeAdmin, email: 'outro@exemplo.com'),
        _recusa<AlunoConflictException>(CodigoErro.emailEmUso, 'email'),
      );
      expect(repo.atualizacaoRecebida, isNull);
    });

    test('e-mail fora do formato -> EMAIL_INVALIDO, sem gravar', () async {
      final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);

      await expectLater(
        () => AlunoService(
          repo,
          hash: _hashFalso,
        ).atualizar(1, identidade: identidadeAdmin, email: 'sem-arroba'),
        _recusa<AlunoValidationException>(CodigoErro.emailInvalido, 'email'),
      );
      expect(repo.atualizacaoRecebida, isNull);
    });

    test('aluno inexistente -> REGISTRO_NAO_ENCONTRADO', () {
      expect(
        () => AlunoService(
          _RepositorioFalso(),
          hash: _hashFalso,
        ).atualizar(99, identidade: identidadeAdmin, nome: 'X'),
        throwsA(isA<AlunoNotFoundException>()),
      );
    });
  });

  group('AlunoService.alterarStatus', () {
    test('inativa sem apagar', () async {
      final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);

      await AlunoService(
        repo,
        hash: _hashFalso,
      ).alterarStatus(1, identidade: identidadeAdmin, status: false);

      expect(repo.existentes[1]!.status, isFalse);
    });

    test('reativa', () async {
      final repo = _RepositorioFalso()
        ..existentes[1] = _alunoExistente(1).copyWith(status: false);

      await AlunoService(
        repo,
        hash: _hashFalso,
      ).alterarStatus(1, identidade: identidadeAdmin, status: true);

      expect(repo.existentes[1]!.status, isTrue);
    });

    test('aluno inexistente -> REGISTRO_NAO_ENCONTRADO', () {
      expect(
        () => AlunoService(
          _RepositorioFalso(),
          hash: _hashFalso,
        ).alterarStatus(99, identidade: identidadeAdmin, status: false),
        throwsA(isA<AlunoNotFoundException>()),
      );
    });
  });

  group('AlunoService.excluir', () {
    test('remove o aluno', () async {
      final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);

      await AlunoService(
        repo,
        hash: _hashFalso,
      ).excluir(1, identidade: identidadeAdmin);

      expect(repo.existentes, isEmpty);
    });

    for (final id in const [99, 0, -1]) {
      test('id $id -> REGISTRO_NAO_ENCONTRADO', () {
        expect(
          () => AlunoService(
            _RepositorioFalso(),
            hash: _hashFalso,
          ).excluir(id, identidade: identidadeAdmin),
          throwsA(isA<AlunoNotFoundException>()),
        );
      });
    }
  });

  group('AlunoService.atualizar — remocao do endereco', () {
    const dono = Identidade(id: 7, papel: Papel.aluno);

    test('admin com removerEndereco chega ao repository', () async {
      final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);

      await AlunoService(
        repo,
        hash: _hashFalso,
      ).atualizar(7, identidade: identidadeAdmin, removerEndereco: true);

      expect(repo.removerEnderecoRecebido, isTrue);
      expect(repo.enderecoRecebido, isNull);
    });

    test('dono com removerEndereco chega ao repository', () async {
      final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);

      await AlunoService(
        repo,
        hash: _hashFalso,
      ).atualizar(7, identidade: dono, removerEndereco: true);

      expect(repo.removerEnderecoRecebido, isTrue);
    });

    test('sem removerEndereco o repository recebe false', () async {
      final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);

      await AlunoService(
        repo,
        hash: _hashFalso,
      ).atualizar(7, identidade: dono, telefone: '11911112222');

      expect(repo.removerEnderecoRecebido, isFalse);
    });

    test('aluno inexistente com removerEndereco -> nao encontrado', () async {
      final repo = _RepositorioFalso();

      await expectLater(
        () => AlunoService(
          repo,
          hash: _hashFalso,
        ).atualizar(99, identidade: identidadeAdmin, removerEndereco: true),
        throwsA(isA<AlunoNotFoundException>()),
      );
    });
  });

  group('AlunoService.atualizar — proprio aluno', () {
    const dono = Identidade(id: 7, papel: Papel.aluno);
    final endereco = EnderecoDto(
      rua: 'Rua das Flores',
      numero: '10',
      bairro: 'Centro',
      cidade: 'Cascavel',
      uf: 'PR',
      cep: '85800000',
    );

    for (final (nome, troca) in const [
      ('nome', {'nome': 'Novo'}),
      ('e-mail', {'email': 'novo@exemplo.com'}),
    ]) {
      test('dono com $nome -> AcessoNegado, nada gravado', () async {
        final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);
        final service = AlunoService(repo, hash: _hashFalso);

        await expectLater(
          () => service.atualizar(
            7,
            identidade: dono,
            nome: troca['nome'],
            email: troca['email'],
            telefone: '11911112222',
          ),
          throwsA(isA<AcessoNegado>()),
        );
        expect(repo.atualizacaoRecebida, isNull);
      });
    }

    test('dono com telefone e endereco chega ao repository', () async {
      final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);

      final aluno = await AlunoService(repo, hash: _hashFalso).atualizar(
        7,
        identidade: dono,
        telefone: '11911112222',
        endereco: endereco,
      );

      expect(aluno.telefone, '11911112222');
      expect(repo.enderecoRecebido!.rua, 'Rua das Flores');
    });

    test(
      'dono com saude chega ao repository; vazio segue como vazio',
      () async {
        final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);

        await AlunoService(repo, hash: _hashFalso).atualizar(
          7,
          identidade: dono,
          restricaoMedica: 'Hernia de disco',
          observacaoSaude: '',
        );

        expect(repo.restricaoRecebida, 'Hernia de disco');
        expect(repo.observacaoRecebida, '');
      },
    );

    test('admin com saude -> AcessoNegado, nada gravado', () async {
      final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);

      await expectLater(
        () => AlunoService(repo, hash: _hashFalso).atualizar(
          1,
          identidade: identidadeAdmin,
          observacaoSaude: 'Evitar impacto',
        ),
        throwsA(isA<AcessoNegado>()),
      );
      expect(repo.atualizacaoRecebida, isNull);
    });

    test('admin nao recebe endereco pelo service', () async {
      final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);

      await AlunoService(repo, hash: _hashFalso).atualizar(
        7,
        identidade: const Identidade(id: 10, papel: Papel.admin),
        nome: 'Admin Mudou',
      );

      expect(repo.enderecoRecebido, isNull);
    });

    test('dono de outro id -> AcessoNegado antes da busca', () async {
      final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);

      await expectLater(
        () => AlunoService(repo, hash: _hashFalso).atualizar(
          7,
          identidade: const Identidade(id: 8, papel: Papel.aluno),
          telefone: '11911112222',
          endereco: endereco,
        ),
        throwsA(isA<AcessoNegado>()),
      );
      expect(repo.buscasPorId, 0);
      expect(repo.atualizacaoRecebida, isNull);
    });

    test('admin aceita e-mail com dominio composto', () async {
      final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);

      final aluno = await AlunoService(repo, hash: _hashFalso).atualizar(
        7,
        identidade: const Identidade(id: 10, papel: Papel.admin),
        email: 'usuario@dominio.com.br',
      );

      expect(aluno.email, 'usuario@dominio.com.br');
    });

    for (final email in const ['..@a.com', 'a..b@a.com']) {
      test('admin recusa "$email" -> EMAIL_INVALIDO, sem gravar', () async {
        final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);

        await expectLater(
          () => AlunoService(repo, hash: _hashFalso).atualizar(
            7,
            identidade: const Identidade(id: 10, papel: Papel.admin),
            email: email,
          ),
          _recusa<AlunoValidationException>(CodigoErro.emailInvalido, 'email'),
        );
        expect(repo.atualizacaoRecebida, isNull);
      });
    }
  });

  group('AlunoService.buscarPerfilProprio', () {
    const dono = Identidade(id: 7, papel: Papel.aluno);

    test('dono com id_endereco devolve o endereco ligado ao aluno', () async {
      final repo = _RepositorioFalso()
        ..existentes[7] = _alunoComIdEndereco(7, 3)
        ..enderecos[3] = _enderecoFalso();

      final perfil = await AlunoService(
        repo,
        hash: _hashFalso,
      ).buscarPerfilProprio(7, identidade: dono);

      expect(perfil.aluno.idAluno, 7);
      expect(perfil.endereco!.rua, 'Rua das Flores');
      expect(repo.buscasDeEndereco, 1);
    });

    test('aluno sem id_endereco: endereco null, sem consultar', () async {
      final repo = _RepositorioFalso()
        ..existentes[7] = _alunoComIdEndereco(7, null);

      final perfil = await AlunoService(
        repo,
        hash: _hashFalso,
      ).buscarPerfilProprio(7, identidade: dono);

      expect(perfil.endereco, isNull);
      expect(repo.buscasDeEndereco, 0);
    });

    test('dono de outro id -> AcessoNegado, sem buscar endereco', () async {
      final repo = _RepositorioFalso()
        ..existentes[7] = _alunoComIdEndereco(7, 3)
        ..enderecos[3] = _enderecoFalso();

      await expectLater(
        () => AlunoService(repo, hash: _hashFalso).buscarPerfilProprio(
          7,
          identidade: const Identidade(id: 8, papel: Papel.aluno),
        ),
        throwsA(isA<AcessoNegado>()),
      );
      expect(repo.buscasDeEndereco, 0);
    });

    test('aluno inexistente -> AlunoNotFoundException', () async {
      final repo = _RepositorioFalso();

      await expectLater(
        () => AlunoService(
          repo,
          hash: _hashFalso,
        ).buscarPerfilProprio(7, identidade: dono),
        throwsA(isA<AlunoNotFoundException>()),
      );
    });
  });

  group('AlunoService.atualizar — CPF e nascimento pelo admin', () {
    test(
      'CPF mascarado chega so com digitos; unicidade exclui o proprio',
      () async {
        final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);

        await AlunoService(
          repo,
          hash: _hashFalso,
        ).atualizar(1, identidade: identidadeAdmin, cpf: '111.444.777-35');

        expect(repo.cpfRecebido, outroCpfValido);
        expect(repo.cpfChecadoExceto, 1);
      },
    );

    test('manter o proprio CPF nao e conflito', () async {
      final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);

      await AlunoService(
        repo,
        hash: _hashFalso,
      ).atualizar(1, identidade: identidadeAdmin, cpf: cpfValido);

      expect(repo.cpfRecebido, cpfValido);
    });

    test('CPF com digito errado -> CPF_INVALIDO, sem gravar', () async {
      final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);

      await expectLater(
        () => AlunoService(
          repo,
          hash: _hashFalso,
        ).atualizar(1, identidade: identidadeAdmin, cpf: '52998224724'),
        _recusa<AlunoValidationException>(CodigoErro.cpfInvalido, 'cpf'),
      );
      expect(repo.atualizacaoRecebida, isNull);
    });

    test('CPF de outro aluno -> CPF_EM_USO, sem gravar', () async {
      final repo = _RepositorioFalso(cpfJaExiste: true)
        ..existentes[1] = _alunoExistente(1);

      await expectLater(
        () => AlunoService(
          repo,
          hash: _hashFalso,
        ).atualizar(1, identidade: identidadeAdmin, cpf: outroCpfValido),
        _recusa<AlunoConflictException>(CodigoErro.cpfEmUso, 'cpf'),
      );
      expect(repo.atualizacaoRecebida, isNull);
    });

    test(
      'formato antes da unicidade: CPF invalido nao consulta o banco',
      () async {
        var consultas = 0;
        final repo = _ContaConsultas(() => consultas++)
          ..existentes[1] = _alunoExistente(1);

        await expectLater(
          () => AlunoService(repo, hash: _hashFalso).atualizar(
            1,
            identidade: identidadeAdmin,
            cpf: '00000000000',
            email: 'novo@exemplo.com',
          ),
          _recusa<AlunoValidationException>(CodigoErro.cpfInvalido, 'cpf'),
        );
        expect(consultas, 0);
      },
    );

    test('nascimento no passado chega ao repository', () async {
      final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);

      await AlunoService(repo, hash: _hashFalso).atualizar(
        1,
        identidade: identidadeAdmin,
        dataNascimento: DateTime(1990, 1, 15),
      );

      expect(repo.nascimentoRecebido, DateTime(1990, 1, 15));
    });

    for (final (rotulo, deslocamento) in const [('hoje', 0), ('amanha', 1)]) {
      test(
        'nascimento $rotulo -> DATA_NASCIMENTO_INVALIDA, sem gravar',
        () async {
          final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);
          final agora = DateTime.now();
          final data = DateTime(
            agora.year,
            agora.month,
            agora.day + deslocamento,
          );

          await expectLater(
            () => AlunoService(
              repo,
              hash: _hashFalso,
            ).atualizar(1, identidade: identidadeAdmin, dataNascimento: data),
            _recusa<AlunoValidationException>(
              CodigoErro.dataNascimentoInvalida,
              'data_nascimento',
            ),
          );
          expect(repo.atualizacaoRecebida, isNull);
        },
      );
    }

    test('endereco do admin chega ao repository', () async {
      final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);

      await AlunoService(repo, hash: _hashFalso).atualizar(
        1,
        identidade: identidadeAdmin,
        endereco: const EnderecoDto(
          rua: 'Rua Nova',
          numero: '5',
          bairro: 'Centro',
          cidade: 'Cascavel',
          uf: 'PR',
          cep: '85800000',
        ),
      );

      expect(repo.enderecoRecebido?.rua, 'Rua Nova');
    });

    for (final (rotulo, cpf, nascimento) in [
      ('CPF', outroCpfValido, null),
      ('nascimento', null, DateTime(1990, 1, 15)),
    ]) {
      test('proprio aluno com $rotulo -> AcessoNegado, nada gravado', () async {
        final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);

        await expectLater(
          () => AlunoService(repo, hash: _hashFalso).atualizar(
            7,
            identidade: const Identidade(id: 7, papel: Papel.aluno),
            cpf: cpf,
            dataNascimento: nascimento,
          ),
          throwsA(isA<AcessoNegado>()),
        );
        expect(repo.atualizacaoRecebida, isNull);
      });
    }
  });

  group('AlunoService.redefinirSenha', () {
    test('admin grava o hash, nunca a senha em claro', () async {
      final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);

      await AlunoService(
        repo,
        hash: _hashFalso,
      ).redefinirSenha(1, identidade: identidadeAdmin, senha: 'Novasenha1#');

      expect(repo.senhaHashRecebida, _hashFalso('Novasenha1#'));
      expect(repo.senhaHashRecebida, isNot(contains('Novasenha1#')));
    });

    for (final identidade in const [
      Identidade(id: 1, papel: Papel.aluno),
      Identidade(id: 2, papel: Papel.professor),
    ]) {
      test('${identidade.papel.name} -> AcessoNegado, nada gravado', () async {
        final repo = _RepositorioFalso()..existentes[1] = _alunoExistente(1);

        await expectLater(
          () => AlunoService(
            repo,
            hash: _hashFalso,
          ).redefinirSenha(1, identidade: identidade, senha: 'Novasenha1#'),
          throwsA(isA<AcessoNegado>()),
        );
        expect(repo.senhaHashRecebida, isNull);
      });
    }

    test('aluno inexistente -> REGISTRO_NAO_ENCONTRADO', () async {
      await expectLater(
        () => AlunoService(
          _RepositorioFalso(),
          hash: _hashFalso,
        ).redefinirSenha(99, identidade: identidadeAdmin, senha: 'Novasenha1#'),
        throwsA(isA<AlunoNotFoundException>()),
      );
    });

    test('id 0 nem chega ao repositorio', () async {
      final repo = _RepositorioFalso();

      await expectLater(
        () => AlunoService(
          repo,
          hash: _hashFalso,
        ).redefinirSenha(0, identidade: identidadeAdmin, senha: 'Novasenha1#'),
        throwsA(isA<AlunoNotFoundException>()),
      );
      expect(repo.senhaHashRecebida, isNull);
    });
  });

  group('AlunoService.buscarCadastro', () {
    test('admin recebe o aluno e o endereco ligado a ele', () async {
      final repo = _RepositorioFalso()
        ..existentes[7] = _alunoComIdEndereco(7, 3)
        ..enderecos[3] = _enderecoFalso();

      final cadastro = await AlunoService(
        repo,
        hash: _hashFalso,
      ).buscarCadastro(7, identidade: identidadeAdmin);

      expect(cadastro.aluno.idAluno, 7);
      expect(cadastro.endereco?.idEndereco, 3);
    });

    test('aluno sem id_endereco: endereco null, sem consultar', () async {
      final repo = _RepositorioFalso()
        ..existentes[7] = _alunoComIdEndereco(7, null);

      final cadastro = await AlunoService(
        repo,
        hash: _hashFalso,
      ).buscarCadastro(7, identidade: identidadeAdmin);

      expect(cadastro.endereco, isNull);
      expect(repo.buscasDeEndereco, 0);
    });

    test('proprio aluno -> AcessoNegado', () async {
      final repo = _RepositorioFalso()..existentes[7] = _alunoExistente(7);

      await expectLater(
        () => AlunoService(repo, hash: _hashFalso).buscarCadastro(
          7,
          identidade: const Identidade(id: 7, papel: Papel.aluno),
        ),
        throwsA(isA<AcessoNegado>()),
      );
      expect(repo.buscasPorId, 0);
    });
  });
}
