import 'dart:async';
import 'dart:convert';

import 'package:drift_postgres/drift_postgres.dart' show PgDate;
import 'package:grazifit_backend/database/database.dart';
import 'package:grazifit_backend/features/pessoas/professor/professor_controller.dart';
import 'package:grazifit_backend/features/pessoas/professor/professor_service.dart';
import 'package:grazifit_backend/shared/erros/professor_exception.dart';
import 'package:grazifit_backend/shared/autorizacao/identidade.dart';
import 'package:grazifit_backend/shared/middleware/error_handler.dart';
import 'package:grazifit_backend/shared/middleware/identidade_middleware.dart';
import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

class _ServicoFalso implements ProfessorService {
  ProfessorData? registro;
  Object? erro;
  int chamadas = 0;
  EnderecoDto? enderecoRecebido;
  EnderecoDto? enderecoAtualizacao;

  /// Falso quando o teste quer um service que não barra quem não é admin.
  bool barrarNaoAdmin = true;

  Future<T> _responder<T>(T Function() acao) async {
    chamadas++;
    if (erro case final falha?) throw falha;
    return acao();
  }

  @override
  Future<ProfessorData> criar({
    required Identidade identidade,
    required String cpf,
    required String senha,
    required String nome,
    required String telefone,
    required String email,
    EnderecoDto? endereco,
  }) => _responder(() {
    enderecoRecebido = endereco;
    return registro = ProfessorData(
      dataCadastro: PgDate.fromDateTime(DateTime(2025, 3, 12)),
      idProfessor: 1,
      idAdminCriador: identidade.id,
      cpf: cpf,
      senhaHash: 'hash-nao-publico',
      nome: nome,
      telefone: telefone,
      email: email,
      status: true,
    );
  });

  /// Professores do fake para a listagem, por id.
  final Map<int, ProfessorData> existentes = {};
  ({int limit, int offset})? paginaPedida;
  bool? filtroAtivoPedido;

  @override
  Future<({List<ProfessorData> itens, int total})> buscarProfessores(
    Identidade identidade, {
    required int limit,
    required int offset,
    bool? ativo,
  }) => _responder(() {
    paginaPedida = (limit: limit, offset: offset);
    filtroAtivoPedido = ativo;
    final todos =
        existentes.values
            .where((p) => ativo == null || p.status == ativo)
            .toList()
          ..sort((a, b) {
            final porNome = a.nome.compareTo(b.nome);
            return porNome != 0
                ? porNome
                : a.idProfessor.compareTo(b.idProfessor);
          });
    return (
      itens: todos.skip(offset).take(limit).toList(),
      total: todos.length,
    );
  });

  @override
  Future<({ProfessorData professor, EnderecoData? endereco})> buscarCadastro(
    Identidade identidade,
    int idProfessor,
  ) => _responder(() {
    if (barrarNaoAdmin) exigirAdmin(identidade);
    if (registro?.idProfessor != idProfessor) {
      throw const ProfessorNotFoundException();
    }
    return (professor: registro!, endereco: enderecoDoCadastro);
  });

  EnderecoData? enderecoDoCadastro;
  String? senhaRedefinida;

  @override
  Future<void> redefinirSenha(
    Identidade identidade,
    int idProfessor, {
    required String senha,
  }) => _responder(() {
    exigirAdmin(identidade);
    if (registro?.idProfessor != idProfessor) {
      throw const ProfessorNotFoundException();
    }
    senhaRedefinida = senha;
  });

  @override
  Future<ProfessorData> buscarPorId(Identidade identidade, int idProfessor) =>
      _responder(() {
        if (registro?.idProfessor != idProfessor) {
          throw const ProfessorNotFoundException();
        }
        return registro!;
      });

  @override
  Future<ProfessorData> atualizar({
    required Identidade identidade,
    required int idProfessor,
    String? nome,
    String? email,
    String? telefone,
    String? senha,
    bool? status,
    EnderecoDto? endereco,
  }) => _responder(() {
    enderecoAtualizacao = endereco;
    final anterior = registro;
    if (anterior == null || anterior.idProfessor != idProfessor) {
      throw const ProfessorNotFoundException();
    }
    return registro = ProfessorData(
      dataCadastro: PgDate.fromDateTime(DateTime(2025, 3, 12)),
      idProfessor: anterior.idProfessor,
      cpf: anterior.cpf,
      senhaHash: senha == null ? anterior.senhaHash : 'hash-alterado',
      nome: nome ?? anterior.nome,
      telefone: telefone ?? anterior.telefone,
      email: email ?? anterior.email,
      status: status ?? anterior.status,
    );
  });

  @override
  Future<void> deletar(Identidade identidade, int idProfessor) =>
      _responder(() {
        if (barrarNaoAdmin) exigirAdmin(identidade);
        if (registro?.idProfessor != idProfessor) {
          throw const ProfessorNotFoundException();
        }
        registro = null;
      });
}

/// Roteia pelo errorHandler, como no servidor: exceções de endereço viram 400.
Future<Response> Function(Request) _comErrorHandler(Handler roteador) {
  final handler = const Pipeline()
      .addMiddleware(errorHandler())
      .addHandler(roteador);
  return (request) async => handler(request);
}

Future<Response> _requisitar(
  ProfessorController controller,
  String metodo,
  String caminho, {
  Object? corpo,
  Identidade? identidade = const Identidade(id: 7, papel: Papel.admin),
}) => _comErrorHandler(controller.router.call)(
  Request(
    metodo,
    Uri.parse('http://localhost$caminho'),
    body: corpo == null ? null : jsonEncode(corpo),
    headers: {'Content-Type': 'application/json'},
    context: {chaveIdentidadeContexto: ?identidade},
  ),
);

void main() {
  late _ServicoFalso service;
  late ProfessorController controller;

  setUp(() {
    service = _ServicoFalso();
    controller = ProfessorController(service);
  });

  test('CRUD HTTP retorna 201, 200, 200 e 204 sem expor senha', () async {
    final criacao = await _requisitar(
      controller,
      'POST',
      '/professor',
      corpo: {
        'cpf': '52998224725',
        'senha': 'Senha#123',
        'nome': 'Professor Teste',
        'telefone': '11999998888',
        'email': 'professor@exemplo.com',
      },
    );
    expect(criacao.statusCode, 201);
    final criado =
        jsonDecode(await criacao.readAsString()) as Map<String, dynamic>;
    expect(criado['id_professor'], 1);
    expect(criado, isNot(contains('senha')));
    expect(criado, isNot(contains('senha_hash')));

    final busca = await _requisitar(controller, 'GET', '/professor/1');
    expect(busca.statusCode, 200);

    final atualizacao = await _requisitar(
      controller,
      'PATCH',
      '/professor/1',
      corpo: {'nome': 'Nome Atualizado', 'status': false},
    );
    expect(atualizacao.statusCode, 200);
    final atualizado =
        jsonDecode(await atualizacao.readAsString()) as Map<String, dynamic>;
    expect(atualizado['nome'], 'Nome Atualizado');
    expect(atualizado['status'], isFalse);

    final exclusao = await _requisitar(controller, 'DELETE', '/professor/1');
    expect(exclusao.statusCode, 204);
  });

  group('regra de senha do professor', () {
    const recusadas = {
      'sem letra maiuscula': 'senhaboa1#',
      'sem caractere especial': 'Senhaboa12',
      'sete caracteres': 'Senha#1',
      'treze caracteres': 'Senhaboa123#x',
    };

    Map<String, Object> corpoCriacao(String senha) => {
      'cpf': '52998224725',
      'senha': senha,
      'nome': 'Professor Teste',
      'telefone': '11999998888',
      'email': 'professor@exemplo.com',
    };

    for (final caso in recusadas.entries) {
      test('POST recusa senha ${caso.key} antes do service', () async {
        final resposta = await _requisitar(
          controller,
          'POST',
          '/professor',
          corpo: corpoCriacao(caso.value),
        );

        expect(resposta.statusCode, 400);
        expect(service.registro, isNull);
      });

      test('PATCH recusa senha ${caso.key} sem trocar o hash', () async {
        await _requisitar(
          controller,
          'POST',
          '/professor',
          corpo: corpoCriacao('Senha#123'),
        );
        final hashAnterior = service.registro!.senhaHash;

        final resposta = await _requisitar(
          controller,
          'PATCH',
          '/professor/1',
          corpo: {'senha': caso.value},
        );

        expect(resposta.statusCode, 400);
        expect(service.registro!.senhaHash, hashAnterior);
      });
    }

    test('POST aceita senha valida', () async {
      final criacao = await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCriacao('Senhaboa1#'),
      );
      expect(criacao.statusCode, 201);
    });

    test(
      'PATCH com senha responde 400 CAMPO_INVALIDO em senha, mesmo valida, sem trocar o hash',
      () async {
        await _requisitar(
          controller,
          'POST',
          '/professor',
          corpo: corpoCriacao('Senha#123'),
        );
        final hashAnterior = service.registro!.senhaHash;

        for (final senha in <Object?>['Nova#senha12', '', '   ', 12345]) {
          final resposta = await _requisitar(
            controller,
            'PATCH',
            '/professor/1',
            corpo: {'senha': senha},
          );
          final json =
              jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;

          expect(resposta.statusCode, 400, reason: '$senha');
          expect(json['codigo'], 'CAMPO_INVALIDO', reason: '$senha');
          expect(json['campo'], 'senha', reason: '$senha');
        }
        expect(service.registro!.senhaHash, hashAnterior);
      },
    );
  });

  test(
    'redefinir senha vazia, em branco ou nao-texto responde CAMPO_INVALIDO em senha',
    () async {
      for (final senha in <Object?>['', '   ', 12345]) {
        service.chamadas = 0;
        final resposta = await _requisitar(
          controller,
          'PATCH',
          '/professor/1/senha',
          corpo: {'senha': senha},
        );
        final json =
            jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;

        expect(resposta.statusCode, 400, reason: '$senha');
        expect(json['codigo'], 'CAMPO_INVALIDO', reason: '$senha');
        expect(json['campo'], 'senha', reason: '$senha');
        expect(service.chamadas, 0, reason: '$senha');
      }
    },
  );

  test('erro interno responde 500 sem a mensagem do erro e loga so o tipo', () async {
    service.erro = Exception('segredo-da-mensagem 52998224725');
    final logs = <String>[];

    final resposta = await runZoned(
      () => _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: {
          'cpf': '52998224725',
          'senha': 'Senha#123',
          'nome': 'Professor Teste',
          'telefone': '11999998888',
          'email': 'professor@exemplo.com',
        },
      ),
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, linha) => logs.add(linha),
      ),
    );

    expect(resposta.statusCode, 500);
    final corpo = await resposta.readAsString();
    expect(corpo, isNot(contains('segredo-da-mensagem')));
    expect(corpo, isNot(contains('52998224725')));
    expect(logs.join('\n'), isNot(contains('segredo-da-mensagem')));
    expect(logs.join('\n'), isNot(contains('52998224725')));
    expect(logs.join('\n'), contains('_Exception'));
  });

  group('GET e DELETE checam admin no controller', () {
    const aluno = Identidade(id: 3, papel: Papel.aluno);
    const professorLogado = Identidade(id: 4, papel: Papel.professor);

    ProfessorData professorFalso() => ProfessorData(
      dataCadastro: PgDate.fromDateTime(DateTime(2025, 3, 12)),
      idProfessor: 1,
      cpf: '52998224725',
      senhaHash: 'hash-nao-publico',
      nome: 'Professor',
      telefone: '11999998888',
      email: 'professor@exemplo.com',
      status: true,
    );

    test(
      'aluno e professor recebem 403 ACESSO_NEGADO mesmo com service que nao barra',
      () async {
        for (final identidade in [aluno, professorLogado]) {
          service.barrarNaoAdmin = false;
          service.registro = professorFalso();

          final busca = await _requisitar(
            controller,
            'GET',
            '/professor/1',
            identidade: identidade,
          );
          final exclusao = await _requisitar(
            controller,
            'DELETE',
            '/professor/1',
            identidade: identidade,
          );

          expect(busca.statusCode, 403, reason: '${identidade.papel}');
          expect(exclusao.statusCode, 403, reason: '${identidade.papel}');
          expect(
            (jsonDecode(await busca.readAsString()) as Map)['codigo'],
            'ACESSO_NEGADO',
          );
          expect(service.chamadas, 0, reason: '${identidade.papel}');
          expect(service.registro, isNotNull);
        }
      },
    );

    test('admin passa por GET e DELETE', () async {
      service.barrarNaoAdmin = false;
      service.registro = professorFalso();

      final busca = await _requisitar(controller, 'GET', '/professor/1');
      final exclusao = await _requisitar(controller, 'DELETE', '/professor/1');

      expect(busca.statusCode, 200);
      expect(exclusao.statusCode, 204);
    });

    test(
      'id invalido com nao admin responde 403, nao 400 (GET e DELETE)',
      () async {
        for (final identidade in [aluno, professorLogado]) {
          final busca = await _requisitar(
            controller,
            'GET',
            '/professor/abc',
            identidade: identidade,
          );
          final exclusao = await _requisitar(
            controller,
            'DELETE',
            '/professor/abc',
            identidade: identidade,
          );

          expect(busca.statusCode, 403, reason: '${identidade.papel} GET');
          expect(exclusao.statusCode, 403, reason: '${identidade.papel} DELETE');
          expect(service.chamadas, 0);
        }
      },
    );
  });

  test('valida forma do POST, PATCH e id antes de chamar o service', () async {
    expect(
      (await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: {},
      )).statusCode,
      400,
    );
    expect(
      (await _requisitar(
        controller,
        'PATCH',
        '/professor/1',
        corpo: {'status': 'sim'},
      )).statusCode,
      400,
    );
    expect(
      (await _requisitar(controller, 'GET', '/professor/abc')).statusCode,
      400,
    );
  });

  test('traduz excecoes de dominio para 400, 409 e 404', () async {
    service.erro = const ProfessorValidationException(
      CodigoErro.cpfInvalido,
      campo: 'cpf',
    );
    final invalido = await _requisitar(
      controller,
      'POST',
      '/professor',
      corpo: {
        'cpf': '123',
        'senha': 'Senha#123',
        'nome': 'Professor',
        'telefone': '11999998888',
        'email': 'professor@exemplo.com',
      },
    );
    expect(invalido.statusCode, 400);

    service.erro = const ProfessorConflictException(
      CodigoErro.emailEmUso,
      campo: 'email',
    );
    expect(
      (await _requisitar(controller, 'GET', '/professor/1')).statusCode,
      409,
    );

    service.erro = const ProfessorNotFoundException();
    final ausente = await _requisitar(controller, 'DELETE', '/professor/1');
    expect(ausente.statusCode, 404);
    final json =
        jsonDecode(await ausente.readAsString()) as Map<String, dynamic>;
    expect(json['codigo'], 'PROFESSOR_NAO_ENCONTRADO');
  });

  group('GET /professor — pagina e filtro', () {
    Future<Map<String, dynamic>> corpoDe(Response resposta) async =>
        jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;

    /// Corpo JSON de uma listagem feita como admin.
    Future<Map<String, dynamic>> corpoDeResposta(String caminho) async =>
        corpoDe(await _requisitar(controller, 'GET', caminho));

    List<Object?> idsDe(Map<String, dynamic> corpo) => (corpo['itens'] as List)
        .map((p) => (p as Map<String, dynamic>)['id_professor'])
        .toList();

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

    setUp(() {
      // Ordem alfabetica: Ana(2), Bruna(4), Caio(3), Diego(1), Elisa(5).
      service.existentes[1] = professor(1, 'Diego');
      service.existentes[2] = professor(2, 'Ana');
      service.existentes[3] = professor(3, 'Caio', ativo: false);
      service.existentes[4] = professor(4, 'Bruna');
      service.existentes[5] = professor(5, 'Elisa');
    });

    test('admin recebe pagina padrao em ordem alfabetica', () async {
      final resposta = await _requisitar(controller, 'GET', '/professor');

      expect(resposta.statusCode, 200);
      expect(service.paginaPedida, (limit: 20, offset: 0));
      final corpo = await corpoDe(resposta);
      expect(idsDe(corpo), [2, 4, 3, 1, 5]);
      expect(corpo['limit'], 20);
      expect(corpo['offset'], 0);
      expect(corpo['total'], 5);
    });

    test('offset e limit fatiam; total e a colecao inteira', () async {
      final corpo = await corpoDeResposta('/professor?limit=2&offset=2');

      expect(idsDe(corpo), [3, 1]);
      expect(corpo['limit'], 2);
      expect(corpo['offset'], 2);
      expect(corpo['total'], 5);
    });

    test('itens so com os campos publicos', () async {
      final corpo = await corpoDeResposta('/professor?limit=1');

      final item = (corpo['itens'] as List).single as Map<String, dynamic>;
      expect(item.keys.toSet(), {
        'id_professor',
        'nome',
        'email',
        'telefone',
        'status',
        'data_cadastro',
      });
      expect(item['data_cadastro'], '2025-03-12');
      expect(item, isNot(contains('cpf')));
      expect(item, isNot(contains('senha_hash')));
      expect(item, isNot(contains('senha')));
    });

    test('GET /professor/<id> do admin traz data_cadastro AAAA-MM-DD', () async {
      service.registro = professor(1, 'Diego');
      final resposta = await _requisitar(controller, 'GET', '/professor/1');

      expect(resposta.statusCode, 200);
      final corpo = await corpoDe(resposta);
      expect(corpo['data_cadastro'], '2025-03-12');
    });

    test('status=ativo lista so ativos e total conta so ativos', () async {
      final resposta = await _requisitar(
        controller,
        'GET',
        '/professor?status=ativo',
      );

      expect(resposta.statusCode, 200);
      expect(service.filtroAtivoPedido, isTrue);
      final corpo = await corpoDe(resposta);
      expect(idsDe(corpo), [2, 4, 1, 5]);
      expect(corpo['total'], 4);
    });

    test(
      'status=inativo lista so inativos e total conta so inativos',
      () async {
        final corpo = await corpoDeResposta('/professor?status=inativo');

        expect(service.filtroAtivoPedido, isFalse);
        expect(idsDe(corpo), [3]);
        expect(corpo['total'], 1);
      },
    );

    test('sem status nao filtra', () async {
      await _requisitar(controller, 'GET', '/professor');

      expect(service.filtroAtivoPedido, isNull);
    });

    test('paginar com filtro devolve so itens do filtro', () async {
      final segunda = await corpoDeResposta(
        '/professor?status=ativo&limit=2&offset=2',
      );

      expect(idsDe(segunda), [1, 5]);
      expect(segunda['total'], 4);
    });

    test('limit=100 e o teto, e passa', () async {
      final resposta = await _requisitar(
        controller,
        'GET',
        '/professor?limit=100',
      );

      expect(resposta.statusCode, 200);
      expect(service.paginaPedida?.limit, 100);
    });

    for (final consulta in const [
      'limit=101',
      'limit=0',
      'limit=-1',
      'limit=abc',
      'limit=',
      'limit=2.5',
      'offset=-1',
      'offset=abc',
      'offset=',
      'status=todos',
      'status=Ativo',
      'status=true',
      'status=',
    ]) {
      test(
        '400 CAMPO_INVALIDO para ?$consulta, sem chegar ao service',
        () async {
          final resposta = await _requisitar(
            controller,
            'GET',
            '/professor?$consulta',
          );

          expect(resposta.statusCode, 400);
          final json = await corpoDe(resposta);
          expect(json['codigo'], 'CAMPO_INVALIDO');
          expect(json['campo'], consulta.split('=').first);
          expect(service.paginaPedida, isNull);
        },
      );
    }

    test('aluno e professor recebem 403, mesmo com query invalida', () async {
      for (final papel in [Papel.aluno, Papel.professor]) {
        final resposta = await _requisitar(
          controller,
          'GET',
          '/professor?limit=abc',
          identidade: Identidade(id: 3, papel: papel),
        );

        expect(resposta.statusCode, 403, reason: papel.name);
        expect((await corpoDe(resposta))['codigo'], 'ACESSO_NEGADO');
      }
      expect(service.paginaPedida, isNull);
    });

    test('sem token responde 401 TOKEN_INVALIDO', () async {
      final resposta = await _requisitar(
        controller,
        'GET',
        '/professor',
        identidade: null,
      );

      expect(resposta.statusCode, 401);
      expect((await corpoDe(resposta))['codigo'], 'TOKEN_INVALIDO');
    });
  });

  test('rejeita requisicao sem identidade', () async {
    final resposta = await _requisitar(
      controller,
      'GET',
      '/professor/1',
      identidade: null,
    );
    expect(resposta.statusCode, 401);
  });
  group('papel checado antes do corpo', () {
    const aluno = Identidade(id: 3, papel: Papel.aluno);

    test('POST de aluno com corpo invalido -> 403 ACESSO_NEGADO', () async {
      final resposta = await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: {},
        identidade: aluno,
      );

      expect(resposta.statusCode, 403);
      final json =
          jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
      expect(json['codigo'], 'ACESSO_NEGADO');
      expect(service.registro, isNull);
    });

    test('PATCH de aluno com corpo invalido -> 403 ACESSO_NEGADO', () async {
      final resposta = await _requisitar(
        controller,
        'PATCH',
        '/professor/1',
        corpo: {'status': 'sim'},
        identidade: aluno,
      );

      expect(resposta.statusCode, 403);
      final json =
          jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
      expect(json['codigo'], 'ACESSO_NEGADO');
    });

    test('admin com corpo invalido segue 400', () async {
      final resposta = await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: {},
      );

      expect(resposta.statusCode, 400);
    });
  });

  group('telefone do professor com 10 a 11 digitos', () {
    Map<String, Object?> corpoCom(String telefone) => {
      'cpf': '52998224725',
      'senha': 'Senha#123',
      'nome': 'Professor Teste',
      'telefone': telefone,
      'email': 'professor@exemplo.com',
    };

    for (final telefone in const ['abc', '119999988', '119999988887']) {
      test('POST recusa "$telefone" sem chegar ao service', () async {
        final resposta = await _requisitar(
          controller,
          'POST',
          '/professor',
          corpo: corpoCom(telefone),
        );

        expect(resposta.statusCode, 400);
        expect(service.registro, isNull);
      });

      test('PATCH recusa "$telefone"', () async {
        final resposta = await _requisitar(
          controller,
          'PATCH',
          '/professor/1',
          corpo: {'telefone': telefone},
        );

        expect(resposta.statusCode, 400);
      });
    }

    test('POST aceita "(11) 99999-8888"', () async {
      final resposta = await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCom('(11) 99999-8888'),
      );

      expect(resposta.statusCode, 201);
    });
  });

  group('endereco do professor', () {
    Map<String, Object?> enderecoValido() => {
      'rua': 'Rua das Flores',
      'numero': '120',
      'complemento': 'Apto 3',
      'bairro': 'Centro',
      'cidade': 'Cascavel',
      'uf': 'PR',
      'cep': '85800000',
    };

    Map<String, Object?> corpoCriacao({
      Map<String, Object?> extra = const {},
    }) => {
      'cpf': '52998224725',
      'senha': 'Senha#123',
      'nome': 'Professor Teste',
      'telefone': '11999998888',
      'email': 'professor@exemplo.com',
      ...extra,
    };

    Future<Map<String, dynamic>> lerJson(Response resposta) async =>
        jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;

    test('endereco completo chega ao service e responde 201', () async {
      final resposta = await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCriacao(extra: {'endereco': enderecoValido()}),
      );

      expect(resposta.statusCode, 201);
      expect(service.enderecoRecebido?.rua, 'Rua das Flores');
      expect(service.enderecoRecebido?.complemento, 'Apto 3');
      expect(service.enderecoRecebido?.cep, '85800000');
    });

    test('sem endereco, ou com endereco nulo, chega null ao service', () async {
      final ausente = await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCriacao(),
      );
      expect(ausente.statusCode, 201);
      expect(service.enderecoRecebido, isNull);

      final nulo = await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCriacao(extra: {'endereco': null}),
      );
      expect(nulo.statusCode, 201);
      expect(service.enderecoRecebido, isNull);
    });

    test(
      'cep ou uf invalidos respondem 400 com o campo, sem chegar ao service',
      () async {
        final casos = <String, Map<String, Object?>>{
          'cep': {...enderecoValido(), 'cep': '85800-000'},
          'uf': {...enderecoValido(), 'uf': 'XX'},
        };

        for (final caso in casos.entries) {
          service.chamadas = 0;
          final resposta = await _requisitar(
            controller,
            'POST',
            '/professor',
            corpo: corpoCriacao(extra: {'endereco': caso.value}),
          );
          final json = await lerJson(resposta);

          expect(resposta.statusCode, 400, reason: caso.key);
          expect(json['codigo'], 'CAMPO_INVALIDO', reason: caso.key);
          expect(json['campo'], 'endereco.${caso.key}');
          expect(service.chamadas, 0);
        }
      },
    );

    test(
      'endereco sem rua responde 400 com o campo, sem chegar ao service',
      () async {
        final semRua = enderecoValido()..remove('rua');
        final resposta = await _requisitar(
          controller,
          'POST',
          '/professor',
          corpo: corpoCriacao(extra: {'endereco': semRua}),
        );
        final json = await lerJson(resposta);

        expect(resposta.statusCode, 400);
        expect(json['codigo'], 'CAMPO_OBRIGATORIO');
        expect(json['campo'], 'endereco.rua');
        expect(service.chamadas, 0);
      },
    );

    test('id_endereco solto no POST responde 400 CAMPO_INVALIDO sem chegar ao service', () async {
      for (final valor in <Object?>[3, '3', null]) {
        service.chamadas = 0;
        final resposta = await _requisitar(
          controller,
          'POST',
          '/professor',
          corpo: corpoCriacao(extra: {'id_endereco': valor}),
        );
        final json = await lerJson(resposta);

        expect(resposta.statusCode, 400, reason: 'valor: $valor');
        expect(json['codigo'], 'CAMPO_INVALIDO');
        expect(json['campo'], 'id_endereco');
        expect(service.chamadas, 0);
      }
    });

    test('PATCH com endereco valido chega ao service e responde 200', () async {
      await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCriacao(),
      );

      final resposta = await _requisitar(
        controller,
        'PATCH',
        '/professor/1',
        corpo: {'endereco': enderecoValido()},
      );

      expect(resposta.statusCode, 200);
      expect(service.enderecoAtualizacao?.rua, 'Rua das Flores');
    });

    test('PATCH com endereco invalido responde 400 com o campo e nao muda o endereco', () async {
      await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCriacao(),
      );
      service.chamadas = 0;

      final resposta = await _requisitar(
        controller,
        'PATCH',
        '/professor/1',
        corpo: {
          'endereco': {...enderecoValido(), 'uf': 'XX'},
        },
      );
      final json = await lerJson(resposta);

      expect(resposta.statusCode, 400);
      expect(json['codigo'], 'CAMPO_INVALIDO');
      expect(json['campo'], 'endereco.uf');
      expect(service.chamadas, 0);
      expect(service.enderecoAtualizacao, isNull);
    });

    test(
      'PATCH recusa id_endereco e endereco nulo sem chegar ao service',
      () async {
        await _requisitar(
          controller,
          'POST',
          '/professor',
          corpo: corpoCriacao(),
        );

        for (final corpo in <Map<String, Object?>>[
          {'id_endereco': 3},
          {'endereco': null},
        ]) {
          service.chamadas = 0;
          final resposta = await _requisitar(
            controller,
            'PATCH',
            '/professor/1',
            corpo: corpo,
          );

          expect(resposta.statusCode, 400, reason: '$corpo');
          expect(service.chamadas, 0, reason: '$corpo');
        }
      },
    );

    test(
      'PATCH de nao admin com endereco responde 403 sem ler o corpo',
      () async {
        await _requisitar(
          controller,
          'POST',
          '/professor',
          corpo: corpoCriacao(),
        );
        service.chamadas = 0;

        final resposta = await _requisitar(
          controller,
          'PATCH',
          '/professor/1',
          corpo: {
            'endereco': {...enderecoValido(), 'uf': 'XX'},
          },
          identidade: const Identidade(id: 3, papel: Papel.aluno),
        );
        final json = await lerJson(resposta);

        expect(resposta.statusCode, 403);
        expect(json['codigo'], 'ACESSO_NEGADO');
        expect(service.chamadas, 0);
      },
    );
  });
}
