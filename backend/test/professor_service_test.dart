import 'dart:convert';

import 'package:drift_postgres/drift_postgres.dart' show PgDate;
import 'package:grazifit_backend/database/database.dart';
import 'package:grazifit_backend/features/auth/criptografia.dart';
import 'package:grazifit_backend/features/pessoas/professor/professor_repository.dart';
import 'package:grazifit_backend/features/pessoas/professor/professor_service.dart';
import 'package:grazifit_backend/shared/erros/professor_exception.dart';
import 'package:grazifit_backend/shared/autorizacao/identidade.dart';
import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:test/test.dart';

class _RepositorioFalso implements ProfessorRepository {
  ProfessorData? registro;
  bool cpfOcupado = false;
  bool emailOcupado = false;
  String? emailConsultado;
  int? idIgnorado;
  EnderecoDto? enderecoCriacao;
  EnderecoDto? enderecoAtualizacao;

  @override
  Future<ProfessorData> create({
    required String cpf,
    required String senhaHash,
    required String nome,
    required String telefone,
    required String email,
    int? idAdminCriador,
    EnderecoDto? endereco,
  }) async {
    enderecoCriacao = endereco;
    return registro = ProfessorData(
      dataCadastro: PgDate.fromDateTime(DateTime(2025, 3, 12)),
      idProfessor: 1,
      idAdminCriador: idAdminCriador,
      cpf: cpf,
      senhaHash: senhaHash,
      nome: nome,
      telefone: telefone,
      email: email,
      status: true,
    );
  }

  @override
  Future<ProfessorData?> buscarPorId(int idProfessor) async =>
      registro?.idProfessor == idProfessor ? registro : null;

  @override
  Future<ProfessorData?> atualizar({
    required int idProfessor,
    String? nome,
    String? email,
    String? telefone,
    String? senhaHash,
    bool? status,
    EnderecoDto? endereco,
  }) async {
    enderecoAtualizacao = endereco;
    final anterior = await buscarPorId(idProfessor);
    if (anterior == null) return null;
    return registro = ProfessorData(
      dataCadastro: PgDate.fromDateTime(DateTime(2025, 3, 12)),
      idProfessor: anterior.idProfessor,
      idAdminCriador: anterior.idAdminCriador,
      cpf: anterior.cpf,
      senhaHash: senhaHash ?? anterior.senhaHash,
      nome: nome ?? anterior.nome,
      telefone: telefone ?? anterior.telefone,
      email: email ?? anterior.email,
      status: status ?? anterior.status,
    );
  }

  @override
  Future<bool> deletar(int idProfessor) async {
    if (registro?.idProfessor != idProfessor) return false;
    registro = null;
    return true;
  }

  final Map<int, EnderecoData> enderecos = {};
  String? hashSenhaAtualizada;

  @override
  Future<EnderecoData?> buscarEndereco(int idEndereco) async =>
      enderecos[idEndereco];

  @override
  Future<bool> atualizarSenha(
    int idProfessor, {
    required String senhaHash,
  }) async {
    if (registro?.idProfessor != idProfessor) return false;
    hashSenhaAtualizada = senhaHash;
    return true;
  }

  @override
  Future<bool> cpfEmUso(String cpf) async => cpfOcupado;

  /// Professores para a listagem. A ordem segue a do repositorio real.
  final List<ProfessorData> lista = [];

  @override
  Future<List<ProfessorData>> buscarProfessores({
    required int limit,
    required int offset,
    bool? ativo,
  }) async => _filtrados(ativo).skip(offset).take(limit).toList();

  @override
  Future<int> countProfessores({bool? ativo}) async => _filtrados(ativo).length;

  List<ProfessorData> _filtrados(bool? ativo) =>
      lista.where((p) => ativo == null || p.status == ativo).toList()..sort((
        a,
        b,
      ) {
        final porNome = a.nome.compareTo(b.nome);
        return porNome != 0 ? porNome : a.idProfessor.compareTo(b.idProfessor);
      });

  @override
  Future<bool> emailEmUso(String email, {int? ignorarIdProfessor}) async {
    emailConsultado = email;
    idIgnorado = ignorarIdProfessor;
    return emailOcupado;
  }
}

void main() {
  const admin = Identidade(id: 7, papel: Papel.admin);
  const aluno = Identidade(id: 8, papel: Papel.aluno);
  late _RepositorioFalso repository;
  late SenhaHasher hasher;
  late ProfessorService service;

  setUp(() {
    repository = _RepositorioFalso();
    hasher = SenhaHasher(
      pepperBase64: base64Encode(List<int>.generate(32, (i) => i)),
    );
    service = ProfessorService(repository, hasher);
  });

  test('criar normaliza dados e gera hash verificavel', () async {
    final professor = await service.criar(
      identidade: admin,
      cpf: '529.982.247-25',
      senha: 'senha123',
      nome: '  Professora Teste  ',
      telefone: ' 11999998888 ',
      email: ' PROFESSORA@EXEMPLO.COM ',
    );

    expect(professor.cpf, '52998224725');
    expect(professor.nome, 'Professora Teste');
    expect(professor.telefone, '11999998888');
    expect(professor.email, 'professora@exemplo.com');
    expect(professor.idAdminCriador, 7);
    expect(
      hasher.verificar(senha: 'senha123', hashArmazenado: professor.senhaHash),
      isTrue,
    );
  });

  test('criar rejeita CPF, email e conflitos antes de inserir', () async {
    Future<void> criar({
      String cpf = '52998224725',
      String email = 'p@exemplo.com',
    }) => service.criar(
      identidade: admin,
      cpf: cpf,
      senha: 'senha123',
      nome: 'Professora',
      telefone: '11999998888',
      email: email,
    );

    await expectLater(
      () => criar(cpf: '11111111111'),
      throwsA(
        isA<ProfessorValidationException>().having(
          (e) => e.codigo,
          'codigo',
          CodigoErro.cpfInvalido,
        ),
      ),
    );
    await expectLater(
      () => criar(email: 'invalido'),
      throwsA(isA<ProfessorValidationException>()),
    );

    repository.cpfOcupado = true;
    await expectLater(criar, throwsA(isA<ProfessorConflictException>()));
    repository.cpfOcupado = false;
    repository.emailOcupado = true;
    await expectLater(criar, throwsA(isA<ProfessorConflictException>()));
    expect(repository.registro, isNull);
  });

  test('buscar, atualizar e deletar cobrem sucesso e id inexistente', () async {
    final criado = await service.criar(
      identidade: admin,
      cpf: '52998224725',
      senha: 'senha123',
      nome: 'Professor',
      telefone: '11999998888',
      email: 'professor@exemplo.com',
    );

    expect(
      (await service.buscarPorId(admin, criado.idProfessor)).nome,
      'Professor',
    );
    final atualizado = await service.atualizar(
      identidade: admin,
      idProfessor: criado.idProfessor,
      nome: '  Professor Atualizado ',
      email: ' NOVO@EXEMPLO.COM ',
      senha: 'novaSenha',
      status: false,
    );
    expect(atualizado.nome, 'Professor Atualizado');
    expect(atualizado.email, 'novo@exemplo.com');
    expect(atualizado.status, isFalse);
    expect(repository.idIgnorado, criado.idProfessor);
    expect(
      hasher.verificar(
        senha: 'novaSenha',
        hashArmazenado: atualizado.senhaHash,
      ),
      isTrue,
    );

    await service.deletar(admin, criado.idProfessor);
    await expectLater(
      () => service.buscarPorId(admin, criado.idProfessor),
      throwsA(isA<ProfessorNotFoundException>()),
    );
    await expectLater(
      () => service.atualizar(
        identidade: admin,
        idProfessor: criado.idProfessor,
        nome: 'Ninguem',
      ),
      throwsA(isA<ProfessorNotFoundException>()),
    );
    await expectLater(
      () => service.deletar(admin, criado.idProfessor),
      throwsA(isA<ProfessorNotFoundException>()),
    );
  });

  group('gestao do professor pelo admin', () {
    ProfessorData cadastrado({int? idEndereco}) => ProfessorData(
      dataCadastro: PgDate.fromDateTime(DateTime(2025, 3, 12)),
      idProfessor: 1,
      idAdminCriador: 7,
      idEndereco: idEndereco,
      cpf: '52998224725',
      senhaHash: 'hash-antigo',
      nome: 'Professor',
      telefone: '11999998888',
      email: 'professor@exemplo.com',
      status: true,
    );

    test('buscarCadastro devolve o endereco ligado ao professor', () async {
      repository.registro = cadastrado(idEndereco: 9);
      repository.enderecos[9] = EnderecoData(
        idEndereco: 9,
        rua: 'Rua das Flores',
        numero: '100',
        bairro: 'Centro',
        cidade: 'Cascavel',
        uf: 'PR',
        cep: '85800000',
        pais: 'Brasil',
      );

      final cadastro = await service.buscarCadastro(admin, 1);

      expect(cadastro.professor.cpf, '52998224725');
      expect(cadastro.endereco?.rua, 'Rua das Flores');
    });

    test('buscarCadastro sem endereco devolve endereco nulo', () async {
      repository.registro = cadastrado();

      final cadastro = await service.buscarCadastro(admin, 1);

      expect(cadastro.endereco, isNull);
    });

    test('buscarCadastro e redefinirSenha recusam quem nao e admin', () async {
      repository.registro = cadastrado();

      await expectLater(
        () => service.buscarCadastro(aluno, 1),
        throwsA(isA<AcessoNegado>()),
      );
      await expectLater(
        () => service.redefinirSenha(aluno, 1, senha: 'Senha#123'),
        throwsA(isA<AcessoNegado>()),
      );
      expect(repository.hashSenhaAtualizada, isNull);
    });

    test(
      'redefinirSenha grava hash verificavel, nunca a senha em claro',
      () async {
        repository.registro = cadastrado();

        await service.redefinirSenha(admin, 1, senha: 'Senha#123');

        final hash = repository.hashSenhaAtualizada!;
        expect(hash, isNot('Senha#123'));
        expect(
          hasher.verificar(senha: 'Senha#123', hashArmazenado: hash),
          isTrue,
        );
      },
    );

    test(
      'redefinirSenha de id inexistente lanca ProfessorNotFoundException',
      () async {
        await expectLater(
          () => service.redefinirSenha(admin, 99, senha: 'Senha#123'),
          throwsA(isA<ProfessorNotFoundException>()),
        );
      },
    );
  });

  group('ProfessorService.buscarProfessores', () {
    ProfessorData professor(int id, String nome, {bool ativo = true}) =>
        ProfessorData(
          dataCadastro: PgDate.fromDateTime(DateTime(2025, 3, 12)),
          idProfessor: id,
          cpf: '5299822472$id',
          senhaHash: 'hash-nao-publico',
          nome: nome,
          telefone: '11999998888',
          email: 'professor$id@exemplo.com',
          status: ativo,
        );

    test('devolve a pagina pedida e o total da colecao', () async {
      repository.lista.addAll([
        professor(1, 'Diego'),
        professor(2, 'Ana'),
        professor(3, 'Caio'),
        professor(4, 'Bruna'),
        professor(5, 'Elisa'),
      ]);

      final pagina = await service.buscarProfessores(
        admin,
        limit: 2,
        offset: 2,
      );

      // Ordem: Ana(2), Bruna(4), Caio(3), Diego(1), Elisa(5).
      expect(pagina.itens.map((p) => p.idProfessor), [3, 1]);
      expect(pagina.total, 5);
    });

    test('filtro de situacao vale para itens e total', () async {
      repository.lista.addAll([
        professor(1, 'Ana'),
        professor(2, 'Bruna', ativo: false),
        professor(3, 'Caio'),
      ]);

      final ativos = await service.buscarProfessores(
        admin,
        limit: 20,
        offset: 0,
        ativo: true,
      );
      final inativos = await service.buscarProfessores(
        admin,
        limit: 20,
        offset: 0,
        ativo: false,
      );

      expect(ativos.itens.map((p) => p.idProfessor), [1, 3]);
      expect(ativos.total, 2);
      expect(inativos.itens.map((p) => p.idProfessor), [2]);
      expect(inativos.total, 1);
    });

    test('nao admin recebe AcessoNegado', () async {
      repository.lista.add(professor(1, 'Ana'));

      await expectLater(
        service.buscarProfessores(aluno, limit: 20, offset: 0),
        throwsA(isA<AcessoNegado>()),
      );
    });
  });

  test('somente administrador pode executar o CRUD', () async {
    await expectLater(
      () => service.criar(
        identidade: aluno,
        cpf: '52998224725',
        senha: 'senha123',
        nome: 'Professor',
        telefone: '11999998888',
        email: 'professor@exemplo.com',
      ),
      throwsA(isA<AcessoNegado>()),
    );
    await expectLater(
      () => service.buscarPorId(aluno, 1),
      throwsA(isA<AcessoNegado>()),
    );
  });

  test('professor consulta o próprio cadastro e edita só os dados permitidos', () async {
    final cadastrado = await repository.create(
      cpf: '52998224725',
      senhaHash: 'hash',
      nome: 'Professora',
      telefone: '11999998888',
      email: 'professor@exemplo.com',
    );
    const titular = Identidade(id: 1, papel: Papel.professor);
    const outro = Identidade(id: 2, papel: Papel.professor);
    final perfil = await service.buscarCadastro(titular, cadastrado.idProfessor);
    expect(perfil.professor.cpf, '52998224725');
    final atualizado = await service.atualizar(
      identidade: titular,
      idProfessor: cadastrado.idProfessor,
      nome: 'Nome atualizado',
      telefone: '11912345678',
    );
    expect(atualizado.nome, 'Nome atualizado');
    await expectLater(
      service.buscarCadastro(outro, cadastrado.idProfessor),
      throwsA(isA<AcessoNegado>()),
    );
    await expectLater(
      service.atualizar(
        identidade: titular,
        idProfessor: cadastrado.idProfessor,
        email: 'outro@exemplo.com',
        status: false,
      ),
      throwsA(isA<AcessoNegado>()),
    );
    expect(repository.registro?.email, cadastrado.email);
    expect(repository.registro?.status, isTrue);
  });

  group('endereco do professor', () {
    const endereco = EnderecoDto(
      rua: 'Rua das Flores',
      numero: '120',
      bairro: 'Centro',
      cidade: 'Cascavel',
      uf: 'PR',
      cep: '85800000',
    );

    Future<ProfessorData> criar({EnderecoDto? endereco}) => service.criar(
      identidade: admin,
      cpf: '52998224725',
      senha: 'Senha#123',
      nome: 'Professor',
      telefone: '11999998888',
      email: 'professor@exemplo.com',
      endereco: endereco,
    );

    test('criar repassa o endereco ao repository', () async {
      await criar(endereco: endereco);

      expect(repository.enderecoCriacao?.rua, 'Rua das Flores');
      expect(repository.enderecoCriacao?.cep, '85800000');
    });

    test('criar sem endereco repassa null ao repository', () async {
      final professor = await criar();

      expect(repository.enderecoCriacao, isNull);
      expect(professor.idProfessor, 1);
    });

    test('atualizar repassa o endereco ao repository', () async {
      final criado = await criar();

      await service.atualizar(
        identidade: admin,
        idProfessor: criado.idProfessor,
        endereco: endereco,
      );

      expect(repository.enderecoAtualizacao?.uf, 'PR');
    });
  });
}
