import 'dart:convert';

import 'package:grazifit_backend/features/vinculos/vinculo_controller.dart';
import 'package:grazifit_backend/features/vinculos/vinculo_service.dart';
import 'package:grazifit_backend/shared/autorizacao/identidade.dart';
import 'package:grazifit_backend/shared/middleware/identidade_middleware.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import 'vinculo_fakes.dart';

const _admin = Identidade(id: 1, papel: Papel.admin);
const _ana = Identidade(id: 10, papel: Papel.professor);
const _bruno = Identidade(id: 11, papel: Papel.professor);
const _aluno = Identidade(id: 1, papel: Papel.aluno);

VinculoRepositoryFalso _cenario() {
  final repo = VinculoRepositoryFalso();
  repo.professores
    ..[10] = (nome: 'Ana', ativo: true)
    ..[11] = (nome: 'Bruno', ativo: true)
    ..[12] = (nome: 'Caio', ativo: false);
  repo.alunos
    ..[1] = AlunoFalso('Davi', diasSemAcesso: 5)
    ..[2] = AlunoFalso('Eva', diasSemAcesso: 1)
    ..[3] = AlunoFalso('Fabio')
    ..[4] = AlunoFalso('Gabi', ativo: false)
    ..[5] = AlunoFalso('Hugo')
    ..[6] = AlunoFalso('Iris', diasSemAcesso: 45)
    ..[7] = AlunoFalso('Joao')
    ..[8] = AlunoFalso('Lia', diasSemAcesso: 29);
  repo.vinculos.addAll([
    VinculoFalso(1, 10, 1),
    VinculoFalso(2, 11, 2),
    VinculoFalso(3, 10, 5, ativo: false),
    VinculoFalso(4, 10, 6),
    VinculoFalso(5, 10, 7),
    VinculoFalso(6, 10, 8),
  ]);
  return repo;
}

void main() {
  late VinculoRepositoryFalso repo;
  late Handler handler;

  setUp(() {
    repo = _cenario();
    handler = VinculoController(VinculoService(repo)).router.call;
  });

  Future<Response> chamar(
    String metodo,
    String caminho, {
    Identidade? como,
    Object? corpo,
  }) async => handler(
    Request(
      metodo,
      Uri.parse('http://localhost$caminho'),
      body: corpo == null ? null : jsonEncode(corpo),
      context: {chaveIdentidadeContexto: ?como},
    ),
  );

  Future<Map<String, dynamic>> json(Response r) async =>
      jsonDecode(await r.readAsString()) as Map<String, dynamic>;

  Future<void> esperaErro(
    Response r,
    int status,
    String codigo, {
    String? campo,
  }) async {
    expect(r.statusCode, status);
    final corpo = await json(r);
    expect(corpo['codigo'], codigo);
    if (campo != null) expect(corpo['campo'], campo);
  }

  group('GET /vinculos', () {
    test('professor ve so os proprios vinculos ativos', () async {
      final r = await chamar('GET', '/vinculos?status=ativo', como: _ana);
      expect(r.statusCode, 200);
      final corpo = await json(r);
      final itens = (corpo['itens'] as List).cast<Map<String, dynamic>>();
      expect(itens.map((i) => i['id_professor']).toSet(), {10});
      expect(itens.map((i) => i['aluno_nome']), [
        'Davi',
        'Iris',
        'Joao',
        'Lia',
      ]);
      expect(corpo['total'], 4);
      expect(repo.professorPedidoNaListagem, 10);
    });

    test('professor nao recebe vinculo de outro professor', () async {
      final corpo = await json(await chamar('GET', '/vinculos', como: _bruno));
      final itens = (corpo['itens'] as List).cast<Map<String, dynamic>>();
      expect(itens.map((i) => i['id_vinculo']), [2]);
    });

    test('admin ve todos e filtra ativos e encerrados', () async {
      final todos = await json(await chamar('GET', '/vinculos', como: _admin));
      expect(todos['total'], 6);
      expect(repo.professorPedidoNaListagem, isNull);

      final encerrados = await json(
        await chamar('GET', '/vinculos?status=encerrado', como: _admin),
      );
      final itens = (encerrados['itens'] as List).cast<Map<String, dynamic>>();
      expect(itens.single['id_vinculo'], 3);
      expect(itens.single['status'], isFalse);
    });

    test('item traz o contrato completo do vinculo', () async {
      final corpo = await json(
        await chamar('GET', '/vinculos?limit=1', como: _bruno),
      );
      expect(corpo.keys, containsAll(['itens', 'limit', 'offset', 'total']));
      expect((corpo['itens'] as List).single, {
        'id_vinculo': 2,
        'id_professor': 11,
        'professor_nome': 'Bruno',
        'id_aluno': 2,
        'aluno_nome': 'Eva',
        'data_inicio': '2026-01-10',
        'data_fim': null,
        'status': true,
        'ultima_avaliacao': null,
      });
    });

    test('busca filtra pelo nome', () async {
      final corpo = await json(
        await chamar('GET', '/vinculos?busca=iri', como: _admin),
      );
      expect(corpo['total'], 1);
    });

    test('aluno recebe 403', () async {
      await esperaErro(
        await chamar('GET', '/vinculos', como: _aluno),
        403,
        'ACESSO_NEGADO',
      );
    });

    test('sem identidade recebe 401', () async {
      await esperaErro(await chamar('GET', '/vinculos'), 401, 'TOKEN_INVALIDO');
    });

    for (final consulta in [
      'status=inativo',
      'limit=0',
      'limit=101',
      'offset=-1',
    ]) {
      test('parametro invalido $consulta vira 400', () async {
        await esperaErro(
          await chamar('GET', '/vinculos?$consulta', como: _admin),
          400,
          'CAMPO_INVALIDO',
          campo: consulta.split('=').first,
        );
      });
    }
  });

  group('POST /vinculos', () {
    test('professor cria vinculo para si', () async {
      final r = await chamar(
        'POST',
        '/vinculos',
        como: _ana,
        corpo: {'id_aluno': 3},
      );
      expect(r.statusCode, 201);
      final corpo = await json(r);
      expect(corpo['id_professor'], 10);
      expect(corpo['id_aluno'], 3);
      expect(corpo['status'], isTrue);
    });

    test('professor enviando id_professor recebe 400', () async {
      await esperaErro(
        await chamar(
          'POST',
          '/vinculos',
          como: _ana,
          corpo: {'id_aluno': 3, 'id_professor': 10},
        ),
        400,
        'CAMPO_INVALIDO',
        campo: 'id_professor',
      );
      expect(repo.escritas, 0);
    });

    test('admin cria para qualquer professor', () async {
      final r = await chamar(
        'POST',
        '/vinculos',
        como: _admin,
        corpo: {'id_aluno': 3, 'id_professor': 11},
      );
      expect(r.statusCode, 201);
      expect((await json(r))['professor_nome'], 'Bruno');
    });

    test('admin sem id_professor recebe 400 CAMPO_OBRIGATORIO', () async {
      await esperaErro(
        await chamar('POST', '/vinculos', como: _admin, corpo: {'id_aluno': 3}),
        400,
        'CAMPO_OBRIGATORIO',
        campo: 'id_professor',
      );
    });

    test('sem id_aluno recebe 400 CAMPO_OBRIGATORIO', () async {
      await esperaErro(
        await chamar(
          'POST',
          '/vinculos',
          como: _ana,
          corpo: <String, Object>{},
        ),
        400,
        'CAMPO_OBRIGATORIO',
        campo: 'id_aluno',
      );
    });

    test(
      'segundo vinculo ativo do aluno recebe 409 VINCULO_JA_ATIVO',
      () async {
        await esperaErro(
          await chamar(
            'POST',
            '/vinculos',
            como: _bruno,
            corpo: {'id_aluno': 1},
          ),
          409,
          'VINCULO_JA_ATIVO',
          campo: 'id_aluno',
        );
        expect(repo.escritas, 0);
      },
    );

    test('aluno com vinculo encerrado pode ser vinculado de novo', () async {
      final r = await chamar(
        'POST',
        '/vinculos',
        como: _bruno,
        corpo: {'id_aluno': 5},
      );
      expect(r.statusCode, 201);
    });

    test(
      'aluno inexistente ou inativo recebe 404 REGISTRO_NAO_ENCONTRADO',
      () async {
        for (final id in [99, 4]) {
          await esperaErro(
            await chamar(
              'POST',
              '/vinculos',
              como: _ana,
              corpo: {'id_aluno': id},
            ),
            404,
            'REGISTRO_NAO_ENCONTRADO',
            campo: 'id_aluno',
          );
        }
      },
    );

    test(
      'professor inexistente ou inativo recebe 404 PROFESSOR_NAO_ENCONTRADO',
      () async {
        for (final id in [99, 12]) {
          await esperaErro(
            await chamar(
              'POST',
              '/vinculos',
              como: _admin,
              corpo: {'id_aluno': 3, 'id_professor': id},
            ),
            404,
            'PROFESSOR_NAO_ENCONTRADO',
            campo: 'id_professor',
          );
        }
      },
    );

    test('aluno recebe 403 mesmo com corpo invalido', () async {
      await esperaErro(
        await chamar('POST', '/vinculos', como: _aluno, corpo: 'x'),
        403,
        'ACESSO_NEGADO',
      );
    });

    test('corpo que nao e objeto recebe 400 JSON_INVALIDO', () async {
      await esperaErro(
        await chamar('POST', '/vinculos', como: _ana, corpo: [1]),
        400,
        'JSON_INVALIDO',
      );
    });

    test('chave desconhecida e id_aluno nao inteiro recebem 400', () async {
      await esperaErro(
        await chamar(
          'POST',
          '/vinculos',
          como: _ana,
          corpo: {'id_aluno': 3, 'x': 1},
        ),
        400,
        'CAMPO_INVALIDO',
        campo: 'x',
      );
      await esperaErro(
        await chamar('POST', '/vinculos', como: _ana, corpo: {'id_aluno': '3'}),
        400,
        'CAMPO_INVALIDO',
        campo: 'id_aluno',
      );
    });
  });

  group('POST /vinculos/<id>/encerrar', () {
    test('professor recebe 403 ACESSO_NEGADO e nada muda', () async {
      await esperaErro(
        await chamar('POST', '/vinculos/1/encerrar', como: _ana),
        403,
        'ACESSO_NEGADO',
      );
      expect(repo.vinculos.first.ativo, isTrue);
    });

    test('aluno recebe 403 ACESSO_NEGADO', () async {
      await esperaErro(
        await chamar('POST', '/vinculos/1/encerrar', como: _aluno),
        403,
        'ACESSO_NEGADO',
      );
    });

    test('admin encerra com status falso e data de fim hoje', () async {
      final r = await chamar('POST', '/vinculos/1/encerrar', como: _admin);
      expect(r.statusCode, 200);
      final corpo = await json(r);
      expect(corpo['status'], isFalse);
      expect(corpo['data_fim'], VinculoRepositoryFalso.hoje);
    });

    test('vinculo ja encerrado recebe 409 REGISTRO_EM_USO', () async {
      await esperaErro(
        await chamar('POST', '/vinculos/3/encerrar', como: _admin),
        409,
        'REGISTRO_EM_USO',
      );
    });

    test('vinculo inexistente recebe 404 e id invalido 400', () async {
      await esperaErro(
        await chamar('POST', '/vinculos/999/encerrar', como: _admin),
        404,
        'REGISTRO_NAO_ENCONTRADO',
      );
      await esperaErro(
        await chamar('POST', '/vinculos/abc/encerrar', como: _admin),
        400,
        'CAMPO_INVALIDO',
        campo: 'id',
      );
    });
  });

  group('GET /vinculos/disponiveis', () {
    test(
      'lista so alunos ativos sem vinculo ativo, em ordem alfabetica',
      () async {
        final r = await chamar('GET', '/vinculos/disponiveis', como: _ana);
        expect(r.statusCode, 200);
        final corpo = await json(r);
        expect(corpo['itens'], [
          {'id_aluno': 3, 'nome': 'Fabio'},
          {'id_aluno': 5, 'nome': 'Hugo'},
        ]);
        expect(corpo['total'], 2);
      },
    );

    test('admin tambem consulta, com busca', () async {
      final corpo = await json(
        await chamar('GET', '/vinculos/disponiveis?busca=hu', como: _admin),
      );
      expect(corpo['itens'], [
        {'id_aluno': 5, 'nome': 'Hugo'},
      ]);
    });

    test('aluno recebe 403', () async {
      await esperaErro(
        await chamar('GET', '/vinculos/disponiveis', como: _aluno),
        403,
        'ACESSO_NEGADO',
      );
    });
  });

  group('GET /vinculos/inativos', () {
    test(
      'lista vinculados sem acesso ha 30 dias ou mais e quem nunca acessou',
      () async {
        final r = await chamar('GET', '/vinculos/inativos', como: _ana);
        expect(r.statusCode, 200);
        final corpo = await json(r);
        expect(corpo['itens'], [
          {'id_aluno': 6, 'nome': 'Iris', 'dias_sem_acesso': 45},
          {'id_aluno': 7, 'nome': 'Joao', 'dias_sem_acesso': null},
        ]);
        expect(corpo['total'], 2);
        expect(repo.professorPedidoNosInativos, 10);
      },
    );

    test('admin e aluno recebem 403', () async {
      for (final quem in [_admin, _aluno]) {
        await esperaErro(
          await chamar('GET', '/vinculos/inativos', como: quem),
          403,
          'ACESSO_NEGADO',
        );
      }
    });
  });

  group('GET /vinculos/alunos/<idAluno>', () {
    test(
      'professor vinculado le dados e saude, sem contadores de treino',
      () async {
        final r = await chamar('GET', '/vinculos/alunos/1', como: _ana);
        expect(r.statusCode, 200);
        final corpo = await json(r);
        expect(corpo.keys.toSet(), {
          'id_aluno',
          'nome',
          'restricao_medica',
          'observacao_saude',
          'vinculo_desde',
          'ultima_avaliacao',
          'imc',
          'ultimo_peso',
          'ultima_altura',
        });
        expect(corpo['restricao_medica'], 'Asma');
        expect(corpo.containsKey('total_treinos'), isFalse);
        expect(corpo.containsKey('execucoes_30_dias'), isFalse);
      },
    );

    test('professor sem vinculo ativo recebe 403', () async {
      for (final caminho in ['/vinculos/alunos/2', '/vinculos/alunos/5']) {
        await esperaErro(
          await chamar('GET', caminho, como: _ana),
          403,
          'ACESSO_NEGADO',
        );
      }
    });

    test('admin nao recebe saude: 403', () async {
      await esperaErro(
        await chamar('GET', '/vinculos/alunos/1', como: _admin),
        403,
        'ACESSO_NEGADO',
      );
    });

    test('id invalido recebe 400', () async {
      await esperaErro(
        await chamar('GET', '/vinculos/alunos/abc', como: _ana),
        400,
        'CAMPO_INVALIDO',
        campo: 'id',
      );
    });
  });
}
