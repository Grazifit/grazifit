@Timeout(Duration(minutes: 2))
library;

import 'dart:convert';

import 'package:grazifit_backend/database/database.dart';
import 'package:grazifit_backend/features/treinos/treino_controller.dart';
import 'package:grazifit_backend/features/treinos/treino_repository.dart';
import 'package:grazifit_backend/features/treinos/treino_service.dart';
import 'package:grazifit_backend/shared/autorizacao/identidade.dart';
import 'package:grazifit_backend/shared/middleware/identidade_middleware.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

/// Integracao contra o PostgreSQL REAL (repository + service + controller).
/// Sem mock de banco: `ck_treino_origem`, a unicidade de `ordem`, o cascade
/// de `treino_exercicio` e a FK `RESTRICT` de `historico_treino` so existem
/// no banco.
///
/// Exige `DATABASE_URL` no ambiente do processo. Dados ficticios apenas:
/// nomes com o prefixo [_prefixo] e e-mails `@treino.test`.
///
/// Cenario: o professor A tem vinculo ativo com o aluno X e vinculo
/// encerrado com o aluno Z; o professor B tem vinculo ativo com o aluno Y.
const _prefixo = 'ZZ-treino-it';

void main() {
  late GraziDatabase db;
  late TreinoController controller;

  late Identidade admin;
  late Identidade profA;
  late Identidade profB;
  late Identidade alunoX;
  late Identidade alunoY;
  late int idAlunoZ;
  late int idEx1;
  late int idEx2;
  late int idExCardio;
  late int idExMobilidade;

  Future<void> limpar() async {
    await db.customStatement(
      'DELETE FROM historico_treino WHERE id_treino IN '
      "(SELECT id_treino FROM treino WHERE nome LIKE '$_prefixo%')",
    );
    await db.customStatement("DELETE FROM treino WHERE nome LIKE '$_prefixo%'");
    await db.customStatement(
      'DELETE FROM vinculo_professor_aluno WHERE id_aluno IN '
      "(SELECT id_aluno FROM aluno WHERE email LIKE '%@treino.test')",
    );
    await db.customStatement(
      "DELETE FROM aluno WHERE email LIKE '%@treino.test'",
    );
    await db.customStatement(
      "DELETE FROM professor WHERE email LIKE '%@treino.test'",
    );
    await db.customStatement(
      "DELETE FROM exercicio WHERE nome LIKE '$_prefixo%'",
    );
    await db.customStatement(
      "DELETE FROM admin WHERE email LIKE '%@treino.test'",
    );
  }

  Future<int> inserir(String sql) async =>
      (await db.customSelect(sql).getSingle()).read<int>('id');

  Future<int> novoProfessor(String cpf, String email) => inserir(
    'INSERT INTO professor (cpf, senha_hash, nome, telefone, email) '
    "VALUES ('$cpf', 'hash', '$_prefixo prof ${email.split('@').first}', "
    "'11900000000', '$email') "
    'RETURNING id_professor AS id',
  );

  Future<int> novoAluno(String cpf, String email) => inserir(
    'INSERT INTO aluno (cpf, senha_hash, nome, data_nascimento, telefone, email) '
    "VALUES ('$cpf', 'hash', '$_prefixo aluno ${email.split('@').first}', "
    "DATE '1995-01-01', "
    "'11900000000', '$email') RETURNING id_aluno AS id",
  );

  setUpAll(() async {
    db = GraziDatabase.doAmbiente();
    try {
      await db.customSelect('SELECT 1').getSingle();
    } catch (e) {
      fail(
        'nao foi possivel conectar ao Postgres.\n'
        'confira a DATABASE_URL no ambiente deste processo.\nerro: $e',
      );
    }
    await limpar();

    final idAdmin = await inserir(
      'INSERT INTO admin (cpf, senha_hash, nome, email) '
      "VALUES ('88000000001', 'hash', '$_prefixo admin', 'admin@treino.test') "
      'RETURNING id_admin AS id',
    );
    admin = Identidade(id: idAdmin, papel: Papel.admin);

    final idA = await novoProfessor('88000000002', 'profa@treino.test');
    final idB = await novoProfessor('88000000003', 'profb@treino.test');
    profA = Identidade(id: idA, papel: Papel.professor);
    profB = Identidade(id: idB, papel: Papel.professor);

    final idX = await novoAluno('88000000004', 'alunox@treino.test');
    final idY = await novoAluno('88000000005', 'alunoy@treino.test');
    idAlunoZ = await novoAluno('88000000006', 'alunoz@treino.test');
    alunoX = Identidade(id: idX, papel: Papel.aluno);
    alunoY = Identidade(id: idY, papel: Papel.aluno);

    await db.customStatement(
      'INSERT INTO vinculo_professor_aluno (id_professor, id_aluno) '
      'VALUES (\$1, \$2), (\$3, \$4)',
      [idA, idX, idB, idY],
    );
    // Vinculo encerrado: nao conta como ativo (D16).
    await db.customStatement(
      'INSERT INTO vinculo_professor_aluno '
      '(id_professor, id_aluno, data_inicio, data_fim, status) '
      'VALUES (\$1, \$2, CURRENT_DATE - 30, CURRENT_DATE - 1, FALSE)',
      [idA, idAlunoZ],
    );

    idEx1 = await inserir(
      'INSERT INTO exercicio (id_admin_criador, nome, instrucoes) '
      "VALUES ($idAdmin, '$_prefixo supino', 'x') RETURNING id_exercicio AS id",
    );
    idEx2 = await inserir(
      'INSERT INTO exercicio (id_admin_criador, nome, instrucoes) '
      "VALUES ($idAdmin, '$_prefixo agachamento', 'x') RETURNING id_exercicio AS id",
    );

    idExCardio = await inserir(
      'INSERT INTO exercicio (id_admin_criador, nome, instrucoes, tipo) '
      "VALUES ($idAdmin, '$_prefixo esteira', 'x', 'cardio') "
      'RETURNING id_exercicio AS id',
    );
    idExMobilidade = await inserir(
      'INSERT INTO exercicio (id_admin_criador, nome, instrucoes, tipo) '
      "VALUES ($idAdmin, '$_prefixo alongamento', 'x', 'mobilidade') "
      'RETURNING id_exercicio AS id',
    );

    controller = TreinoController(TreinoService(TreinoRepository(db)));
  });

  tearDownAll(() async {
    await limpar();
    await db.close();
  });

  var contador = 0;
  String nomeNovo() => '$_prefixo ${++contador}';

  Future<Response> chamar(
    String metodo,
    String caminho, {
    Identidade? identidade,
    Object? corpo,
  }) {
    return controller.router.call(
      Request(
        metodo,
        Uri.parse('http://localhost$caminho'),
        body: corpo == null ? null : jsonEncode(corpo),
        headers: {'Content-Type': 'application/json'},
        context: {chaveIdentidadeContexto: ?identidade},
      ),
    );
  }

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
    expect(corpo['campo'], campo);
  }

  Map<String, dynamic> item(int idExercicio, {int series = 3, int reps = 10}) =>
      {
        'id_exercicio': idExercicio,
        'series': series,
        'repeticoes': reps,
        'carga': '20kg',
      };

  /// Cria via API e devolve o JSON de resposta (espera 201).
  Future<Map<String, dynamic>> criar(
    Identidade quem, {
    Map<String, dynamic> extra = const {},
    List<Map<String, dynamic>>? exercicios,
  }) async {
    final r = await chamar(
      'POST',
      '/treinos',
      identidade: quem,
      corpo: {
        'nome': nomeNovo(),
        'tipo': 'forca',
        'exercicios': exercicios ?? [item(idEx1), item(idEx2, series: 4)],
        ...extra,
      },
    );
    final corpo = await r.readAsString();
    expect(r.statusCode, 201, reason: corpo);
    return jsonDecode(corpo) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> criarLivre() => criar(admin);
  Future<Map<String, dynamic>> criarDoX() =>
      criar(profA, extra: {'id_aluno': alunoX.id});

  group('prescricao por tipo de exercicio', () {
    Map<String, dynamic> cardio({int minutos = 30}) => {
      'id_exercicio': idExCardio,
      'duracao_minutos': minutos,
    };
    Map<String, dynamic> mobilidade({int series = 3, int segundos = 30}) => {
      'id_exercicio': idExMobilidade,
      'series': series,
      'duracao_segundos': segundos,
    };

    Future<Response> tentar(List<Map<String, dynamic>> exercicios) => chamar(
      'POST',
      '/treinos',
      identidade: admin,
      corpo: {'nome': nomeNovo(), 'tipo': 'cardio', 'exercicios': exercicios},
    );

    test('cardio guarda so a duracao em minutos', () async {
      final t = await criar(admin, exercicios: [cardio(minutos: 45)]);
      final e = (t['exercicios'] as List).single as Map<String, dynamic>;
      expect(e['tipo'], 'cardio');
      expect(e['duracao_minutos'], 45);
      expect(e['series'], isNull);
      expect(e['repeticoes'], isNull);
      expect(e['carga'], isNull);
      expect(e['duracao_segundos'], isNull);
    });

    test('mobilidade guarda series e duracao em segundos', () async {
      final t = await criar(admin, exercicios: [mobilidade(series: 4, segundos: 40)]);
      final e = (t['exercicios'] as List).single as Map<String, dynamic>;
      expect(e['tipo'], 'mobilidade');
      expect(e['series'], 4);
      expect(e['duracao_segundos'], 40);
      expect(e['repeticoes'], isNull);
      expect(e['carga'], isNull);
      expect(e['duracao_minutos'], isNull);
    });

    test('musculacao continua com series, repeticoes e carga', () async {
      final t = await criar(admin, exercicios: [item(idEx1)]);
      final e = (t['exercicios'] as List).single as Map<String, dynamic>;
      expect(e['tipo'], 'musculacao');
      expect(e['series'], 3);
      expect(e['repeticoes'], 10);
      expect(e['carga'], '20kg');
      expect(e['duracao_minutos'], isNull);
      expect(e['duracao_segundos'], isNull);
    });

    test('os tres tipos no mesmo treino, na ordem enviada', () async {
      final t = await criar(
        admin,
        exercicios: [mobilidade(), item(idEx1), cardio()],
      );
      final ex = (t['exercicios'] as List).cast<Map<String, dynamic>>();
      expect(ex.map((e) => e['tipo']), ['mobilidade', 'musculacao', 'cardio']);
      expect(ex.map((e) => e['ordem']), [1, 2, 3]);

      final lido = await json(
        await chamar(
          'GET',
          '/treinos/livres/${t['id_treino']}',
          identidade: alunoX,
        ),
      );
      final lidos = (lido['exercicios'] as List).cast<Map<String, dynamic>>();
      expect(lidos.map((e) => e['duracao_segundos']), [30, null, null]);
      expect(lidos.map((e) => e['duracao_minutos']), [null, null, 30]);
    });

    test('cardio com carga, series ou repeticoes -> CAMPO_INVALIDO', () async {
      for (final extra in [
        {'carga': '10kg'},
        {'series': 3},
        {'repeticoes': 10},
        {'duracao_segundos': 30},
      ]) {
        await esperaErro(
          await tentar([
            {...cardio(), ...extra},
          ]),
          400,
          'CAMPO_INVALIDO',
          campo: 'exercicios[0].${extra.keys.single}',
        );
      }
    });

    test('cardio sem duracao_minutos -> CAMPO_OBRIGATORIO', () async {
      await esperaErro(
        await tentar([
          {'id_exercicio': idExCardio},
        ]),
        400,
        'CAMPO_OBRIGATORIO',
        campo: 'exercicios[0].duracao_minutos',
      );
    });

    test('mobilidade: sem series ou sem duracao, e com extras', () async {
      await esperaErro(
        await tentar([
          {'id_exercicio': idExMobilidade, 'duracao_segundos': 30},
        ]),
        400,
        'CAMPO_OBRIGATORIO',
        campo: 'exercicios[0].series',
      );
      await esperaErro(
        await tentar([
          {'id_exercicio': idExMobilidade, 'series': 3},
        ]),
        400,
        'CAMPO_OBRIGATORIO',
        campo: 'exercicios[0].duracao_segundos',
      );
      for (final extra in [
        {'repeticoes': 10},
        {'carga': '5kg'},
        {'duracao_minutos': 2},
      ]) {
        await esperaErro(
          await tentar([
            {...mobilidade(), ...extra},
          ]),
          400,
          'CAMPO_INVALIDO',
          campo: 'exercicios[0].${extra.keys.single}',
        );
      }
    });

    test('musculacao sem carga ou com duracao -> erro no item certo', () async {
      await esperaErro(
        await tentar([
          item(idEx1),
          {'id_exercicio': idEx1, 'series': 3, 'repeticoes': 10},
        ]),
        400,
        'CAMPO_OBRIGATORIO',
        campo: 'exercicios[1].carga',
      );
      await esperaErro(
        await tentar([
          {...item(idEx1), 'duracao_minutos': 5},
        ]),
        400,
        'CAMPO_INVALIDO',
        campo: 'exercicios[0].duracao_minutos',
      );
    });

    test('duracao zero, negativa ou nao inteira -> CAMPO_INVALIDO', () async {
      for (final valor in <Object>[0, -5, 1.5, '30']) {
        await esperaErro(
          await tentar([
            {'id_exercicio': idExCardio, 'duracao_minutos': valor},
          ]),
          400,
          'CAMPO_INVALIDO',
          campo: 'exercicios[0].duracao_minutos',
        );
      }
    });

    test('atualizar troca a lista por itens de outro tipo', () async {
      final t = await criarLivre();
      final r = await chamar(
        'PATCH',
        '/treinos/${t['id_treino']}',
        identidade: admin,
        corpo: {
          'exercicios': [cardio(minutos: 20), mobilidade()],
        },
      );
      expect(r.statusCode, 200);
      final ex = ((await json(r))['exercicios'] as List)
          .cast<Map<String, dynamic>>();
      expect(ex.map((e) => e['tipo']), ['cardio', 'mobilidade']);
      expect(ex[0]['duracao_minutos'], 20);
    });

    test('o banco recusa prescricao fora da forma de qualquer tipo', () async {
      final t = await criarLivre();
      await expectLater(
        db.customStatement(
          'INSERT INTO treino_exercicio '
          '(id_treino, id_exercicio, ordem, duracao_minutos, carga) '
          'VALUES (\$1, \$2, 99, 10, \'5kg\')',
          [t['id_treino'], idExCardio],
        ),
        throwsA(anything),
      );
    });
  });

  group('criar', () {
    test(
      'admin sem aluno/professor cria treino livre; ordem vem da posicao',
      () async {
        final t = await criarLivre();
        expect(t['id_admin'], admin.id);
        expect(t['id_aluno'], isNull);
        expect(t['id_professor'], isNull);
        final ex = (t['exercicios'] as List).cast<Map<String, dynamic>>();
        expect(ex.map((e) => e['ordem']), [1, 2]);
        expect(ex.map((e) => e['id_exercicio']), [idEx1, idEx2]);
        expect(ex[1]['series'], 4);
        expect(ex[0]['carga'], '20kg');
        // Leitura junta nome e dificuldade do exercicio.
        expect(ex[0]['nome'], '$_prefixo supino');
        expect(ex[1]['nome'], '$_prefixo agachamento');
        expect(ex.map((e) => e['dificuldade']), ['iniciante', 'iniciante']);
      },
    );

    test(
      'admin cria personalizado informando o par com vinculo ativo',
      () async {
        final t = await criar(
          admin,
          extra: {'id_aluno': alunoX.id, 'id_professor': profA.id},
        );
        expect(t['id_admin'], isNull);
        expect(t['id_aluno'], alunoX.id);
        expect(t['id_professor'], profA.id);
      },
    );

    test('professor cria personalizado dele para aluno vinculado', () async {
      final t = await criarDoX();
      expect(t['id_professor'], profA.id);
      expect(t['id_aluno'], alunoX.id);
      expect(t['id_admin'], isNull);
    });

    test('lista de exercicios vazia e aceita', () async {
      final t = await criar(admin, exercicios: <Map<String, dynamic>>[]);
      expect(t['exercicios'], isEmpty);
    });

    test('professor + aluno de outro professor -> 403', () async {
      final r = await chamar(
        'POST',
        '/treinos',
        identidade: profA,
        corpo: {
          'nome': nomeNovo(),
          'tipo': 'forca',
          'exercicios': <Object?>[],
          'id_aluno': alunoY.id,
        },
      );
      await esperaErro(r, 403, 'ACESSO_NEGADO');
    });

    test('professor + aluno com vinculo encerrado -> 403', () async {
      final r = await chamar(
        'POST',
        '/treinos',
        identidade: profA,
        corpo: {
          'nome': nomeNovo(),
          'tipo': 'forca',
          'exercicios': <Object?>[],
          'id_aluno': idAlunoZ,
        },
      );
      await esperaErro(r, 403, 'ACESSO_NEGADO');
    });

    test('professor nao cria livre: id_aluno obrigatorio', () async {
      final r = await chamar(
        'POST',
        '/treinos',
        identidade: profA,
        corpo: {'nome': nomeNovo(), 'tipo': 'forca', 'exercicios': <Object?>[]},
      );
      await esperaErro(r, 400, 'CAMPO_OBRIGATORIO', campo: 'id_aluno');
    });

    test('professor nao cria em nome de outro professor -> 403', () async {
      final r = await chamar(
        'POST',
        '/treinos',
        identidade: profA,
        corpo: {
          'nome': nomeNovo(),
          'tipo': 'forca',
          'exercicios': <Object?>[],
          'id_aluno': alunoY.id,
          'id_professor': profB.id,
        },
      );
      await esperaErro(r, 403, 'ACESSO_NEGADO');
    });

    test('aluno nao cria -> 403', () async {
      final r = await chamar(
        'POST',
        '/treinos',
        identidade: alunoX,
        corpo: {'nome': nomeNovo(), 'tipo': 'forca', 'exercicios': <Object?>[]},
      );
      await esperaErro(r, 403, 'ACESSO_NEGADO');
    });

    test('sem token -> 401', () async {
      final r = await chamar('POST', '/treinos', corpo: {});
      await esperaErro(r, 401, 'TOKEN_INVALIDO');
    });

    test('admin com so um lado do par -> CAMPO_OBRIGATORIO', () async {
      var r = await chamar(
        'POST',
        '/treinos',
        identidade: admin,
        corpo: {
          'nome': nomeNovo(),
          'tipo': 'forca',
          'exercicios': <Object?>[],
          'id_aluno': alunoX.id,
        },
      );
      await esperaErro(r, 400, 'CAMPO_OBRIGATORIO', campo: 'id_professor');
      r = await chamar(
        'POST',
        '/treinos',
        identidade: admin,
        corpo: {
          'nome': nomeNovo(),
          'tipo': 'forca',
          'exercicios': <Object?>[],
          'id_professor': profA.id,
        },
      );
      await esperaErro(r, 400, 'CAMPO_OBRIGATORIO', campo: 'id_aluno');
    });

    test('admin liga qualquer aluno e professor, mesmo sem vinculo', () async {
      // profB nao tem vinculo com o alunoX (decisao do time: o Admin ainda
      // nao controla vinculos).
      final t = await criar(
        admin,
        extra: {'id_aluno': alunoX.id, 'id_professor': profB.id},
      );
      expect(t['id_admin'], isNull);
      expect(t['id_aluno'], alunoX.id);
      expect(t['id_professor'], profB.id);
      expect(t['aluno_nome'], '$_prefixo aluno alunox');
      expect(t['professor_nome'], '$_prefixo prof profb');
    });

    test(
      'admin com aluno ou professor inexistente -> CAMPO_INVALIDO',
      () async {
        Future<Response> post(Map<String, dynamic> pessoas) => chamar(
          'POST',
          '/treinos',
          identidade: admin,
          corpo: {
            'nome': nomeNovo(),
            'tipo': 'forca',
            'exercicios': <Object?>[],
            ...pessoas,
          },
        );

        await esperaErro(
          await post({'id_aluno': 2147483000, 'id_professor': profA.id}),
          400,
          'CAMPO_INVALIDO',
          campo: 'id_aluno',
        );
        await esperaErro(
          await post({'id_aluno': alunoX.id, 'id_professor': 2147483000}),
          400,
          'CAMPO_INVALIDO',
          campo: 'id_professor',
        );
      },
    );

    test('validacao de forma', () async {
      Future<Response> post(Map<String, dynamic> corpo) => chamar(
        'POST',
        '/treinos',
        identidade: admin,
        corpo: {
          'nome': nomeNovo(),
          'tipo': 'forca',
          'exercicios': [item(idEx1)],
          ...corpo,
        },
      );

      await esperaErro(
        await post({'tipo': 'yoga'}),
        400,
        'CAMPO_INVALIDO',
        campo: 'tipo',
      );
      await esperaErro(
        await post({'nome': '   '}),
        400,
        'CAMPO_INVALIDO',
        campo: 'nome',
      );
      await esperaErro(
        await post({'nome': 'x' * 121}),
        400,
        'CAMPO_INVALIDO',
        campo: 'nome',
      );
      await esperaErro(
        await post({'exercicios': 'nao-lista'}),
        400,
        'CAMPO_INVALIDO',
        campo: 'exercicios',
      );
      await esperaErro(
        await post({'ordem': 1}),
        400,
        'CAMPO_INVALIDO',
        campo: 'ordem',
      );
      await esperaErro(
        await post({
          'exercicios': [item(idEx1, series: 0)],
        }),
        400,
        'CAMPO_INVALIDO',
        campo: 'exercicios[0].series',
      );
      await esperaErro(
        await post({
          'exercicios': [
            {...item(idEx1), 'ordem': 1},
          ],
        }),
        400,
        'CAMPO_INVALIDO',
        campo: 'exercicios[0].ordem',
      );
      await esperaErro(
        await post({
          'exercicios': [
            {...item(idEx1), 'carga': 'x' * 31},
          ],
        }),
        400,
        'CAMPO_INVALIDO',
        campo: 'exercicios[0].carga',
      );
      await esperaErro(
        await post({
          'exercicios': [
            item(idEx1),
            {'id_exercicio': idEx2, 'series': 3, 'repeticoes': 10},
          ],
        }),
        400,
        'CAMPO_OBRIGATORIO',
        campo: 'exercicios[1].carga',
      );
    });

    test(
      'exercicio inexistente aponta o item culpado e nao grava nada',
      () async {
        final nome = nomeNovo();
        final r = await chamar(
          'POST',
          '/treinos',
          identidade: admin,
          corpo: {
            'nome': nome,
            'tipo': 'forca',
            'exercicios': [item(idEx1), item(2147483000)],
          },
        );
        await esperaErro(
          r,
          400,
          'CAMPO_INVALIDO',
          campo: 'exercicios[1].id_exercicio',
        );
        final gravado = await db
            .customSelect("SELECT 1 FROM treino WHERE nome = '$nome'")
            .get();
        expect(gravado, isEmpty);
      },
    );
  });

  group('buscar', () {
    test('aluno le o proprio e os livres, nao o de outro aluno', () async {
      final proprio = await criarDoX();
      final livre = await criarLivre();
      final doY = await criar(profB, extra: {'id_aluno': alunoY.id});

      var r = await chamar(
        'GET',
        '/treinos/${proprio['id_treino']}',
        identidade: alunoX,
      );
      expect(r.statusCode, 200);
      r = await chamar(
        'GET',
        '/treinos/${livre['id_treino']}',
        identidade: alunoX,
      );
      expect(r.statusCode, 200);
      r = await chamar(
        'GET',
        '/treinos/${doY['id_treino']}',
        identidade: alunoX,
      );
      await esperaErro(r, 403, 'ACESSO_NEGADO');
    });

    test('professor le o dele, nao o de outro professor', () async {
      final t = await criarDoX();
      var r = await chamar(
        'GET',
        '/treinos/${t['id_treino']}',
        identidade: profA,
      );
      expect(r.statusCode, 200);
      expect((await json(r))['exercicios'], hasLength(2));
      r = await chamar('GET', '/treinos/${t['id_treino']}', identidade: profB);
      await esperaErro(r, 403, 'ACESSO_NEGADO');
    });

    test('professor perde a leitura quando o vinculo nao esta ativo', () async {
      final idTreino = await inserir(
        'INSERT INTO treino (id_aluno, id_professor, nome, tipo) '
        "VALUES ($idAlunoZ, ${profA.id}, '${nomeNovo()}', 'forca') "
        'RETURNING id_treino AS id',
      );
      final r = await chamar('GET', '/treinos/$idTreino', identidade: profA);
      await esperaErro(r, 403, 'ACESSO_NEGADO');
      final admLe = await chamar(
        'GET',
        '/treinos/$idTreino',
        identidade: admin,
      );
      expect(admLe.statusCode, 200);
    });

    test('404 inexistente e 400 id invalido', () async {
      await esperaErro(
        await chamar('GET', '/treinos/2147483000', identidade: admin),
        404,
        'REGISTRO_NAO_ENCONTRADO',
      );
      await esperaErro(
        await chamar('GET', '/treinos/abc', identidade: admin),
        400,
        'CAMPO_INVALIDO',
        campo: 'id',
      );
    });

    test('/treinos/livres continua antes de /treinos/<id>', () async {
      await criarLivre();
      final r = await chamar('GET', '/treinos/livres', identidade: alunoX);
      expect(r.statusCode, 200);
      expect((await json(r))['itens'], isNotEmpty);
    });
  });

  group('detalhe do treino livre (GET /treinos/livres/{id})', () {
    test('qualquer perfil le o livre, com nome e dificuldade', () async {
      final livre = await criarLivre();
      final id = livre['id_treino'];

      for (final quem in [admin, profA, profB, alunoX, alunoY]) {
        final r = await chamar('GET', '/treinos/livres/$id', identidade: quem);
        expect(r.statusCode, 200, reason: '${quem.papel}');
        final t = await json(r);
        expect(t['id_treino'], id);
        expect(t['id_admin'], admin.id);
        final ex = (t['exercicios'] as List).cast<Map<String, dynamic>>();
        expect(ex.map((e) => e['id_exercicio']), [idEx1, idEx2]);
        expect(ex.map((e) => e['nome']), [
          '$_prefixo supino',
          '$_prefixo agachamento',
        ]);
        expect(ex.map((e) => e['ordem']), [1, 2]);
        expect(ex[0]['dificuldade'], 'iniciante');
        expect(ex[1]['series'], 4);
        expect(ex[0]['carga'], '20kg');
      }
    });

    test(
      'personalizado nao e achado por esta rota: 404 ate para o admin',
      () async {
        final doX = await criarDoX();
        for (final quem in [admin, profA, alunoX]) {
          await esperaErro(
            await chamar(
              'GET',
              '/treinos/livres/${doX['id_treino']}',
              identidade: quem,
            ),
            404,
            'REGISTRO_NAO_ENCONTRADO',
          );
        }
      },
    );

    test('inexistente 404, id invalido 400 e sem token 401', () async {
      await esperaErro(
        await chamar('GET', '/treinos/livres/2147483000', identidade: admin),
        404,
        'REGISTRO_NAO_ENCONTRADO',
      );
      await esperaErro(
        await chamar('GET', '/treinos/livres/abc', identidade: admin),
        400,
        'CAMPO_INVALIDO',
        campo: 'id',
      );
      await esperaErro(
        await chamar('GET', '/treinos/livres/1'),
        401,
        'TOKEN_INVALIDO',
      );
    });

    test('o treino sem exercicios devolve a lista vazia', () async {
      final vazio = await criar(admin, exercicios: <Map<String, dynamic>>[]);
      final r = await chamar(
        'GET',
        '/treinos/livres/${vazio['id_treino']}',
        identidade: alunoX,
      );
      expect(r.statusCode, 200);
      expect((await json(r))['exercicios'], isEmpty);
    });
  });

  group('personalizados do admin', () {
    test(
      'lista filtra por origem e traz o nome de aluno e professor',
      () async {
        final livre = await criarLivre();
        final pers = await criarDoX();

        Future<List<Map<String, dynamic>>> itens(String query) async {
          final r = await chamar('GET', '/treinos$query', identidade: admin);
          expect(r.statusCode, 200);
          return ((await json(r))['itens'] as List)
              .cast<Map<String, dynamic>>();
        }

        final personalizados = await itens('?origem=personalizado&limit=100');
        final ids = personalizados.map((t) => t['id_treino']);
        expect(ids, contains(pers['id_treino']));
        expect(ids, isNot(contains(livre['id_treino'])));
        expect(personalizados.every((t) => t['id_admin'] == null), isTrue);
        final dele = personalizados.firstWhere(
          (t) => t['id_treino'] == pers['id_treino'],
        );
        expect(dele['aluno_nome'], '$_prefixo aluno alunox');
        expect(dele['professor_nome'], '$_prefixo prof profa');

        final livres = await itens('?origem=livre&limit=100');
        expect(livres.map((t) => t['id_treino']), contains(livre['id_treino']));
        expect(
          livres.map((t) => t['id_treino']),
          isNot(contains(pers['id_treino'])),
        );
        expect(livres.every((t) => t['id_admin'] != null), isTrue);
        final nomeLivre = livres.firstWhere(
          (t) => t['id_treino'] == livre['id_treino'],
        );
        expect(nomeLivre['aluno_nome'], isNull);
        expect(nomeLivre['professor_nome'], isNull);
      },
    );

    test('origem invalida -> 400', () async {
      await esperaErro(
        await chamar('GET', '/treinos?origem=outra', identidade: admin),
        400,
        'CAMPO_INVALIDO',
        campo: 'origem',
      );
    });

    test('professor tambem filtra por origem, dentro do seu escopo', () async {
      final doX = await criarDoX();
      final r = await chamar(
        'GET',
        '/treinos?origem=personalizado&limit=100',
        identidade: profA,
      );
      expect(r.statusCode, 200);
      final ids = ((await json(r))['itens'] as List)
          .cast<Map<String, dynamic>>()
          .map((t) => t['id_treino']);
      expect(ids, contains(doX['id_treino']));
    });

    test(
      'admin troca aluno e professor juntos e o treino muda de dono',
      () async {
        final t = await criarDoX();
        final url = '/treinos/${t['id_treino']}';

        final r = await chamar(
          'PATCH',
          url,
          identidade: admin,
          corpo: {'id_aluno': alunoY.id, 'id_professor': profB.id},
        );
        expect(r.statusCode, 200);
        final novo = await json(r);
        expect(novo['id_aluno'], alunoY.id);
        expect(novo['id_professor'], profB.id);
        expect(novo['aluno_nome'], '$_prefixo aluno alunoy');
        expect(novo['professor_nome'], '$_prefixo prof profb');
        expect(novo['id_admin'], isNull);
        expect(novo['exercicios'], hasLength(2));

        // O professor antigo perde o acesso; o novo (com vinculo ativo) ganha.
        await esperaErro(
          await chamar('GET', url, identidade: profA),
          403,
          'ACESSO_NEGADO',
        );
        expect((await chamar('GET', url, identidade: profB)).statusCode, 200);
        expect((await chamar('GET', url, identidade: alunoY)).statusCode, 200);
        await esperaErro(
          await chamar('GET', url, identidade: alunoX),
          403,
          'ACESSO_NEGADO',
        );
      },
    );

    test('troca junto com nome e exercicios no mesmo PATCH', () async {
      final t = await criarDoX();
      final nome = nomeNovo();
      final r = await chamar(
        'PATCH',
        '/treinos/${t['id_treino']}',
        identidade: admin,
        corpo: {
          'nome': nome,
          'id_aluno': alunoY.id,
          'id_professor': profB.id,
          'exercicios': [item(idEx2)],
        },
      );
      expect(r.statusCode, 200);
      final novo = await json(r);
      expect(novo['nome'], nome);
      expect(novo['id_aluno'], alunoY.id);
      expect(novo['exercicios'], hasLength(1));
    });

    test('so um dos dois -> CAMPO_OBRIGATORIO do outro', () async {
      final t = await criarDoX();
      final url = '/treinos/${t['id_treino']}';
      await esperaErro(
        await chamar(
          'PATCH',
          url,
          identidade: admin,
          corpo: {'id_professor': profB.id},
        ),
        400,
        'CAMPO_OBRIGATORIO',
        campo: 'id_aluno',
      );
      await esperaErro(
        await chamar(
          'PATCH',
          url,
          identidade: admin,
          corpo: {'id_aluno': alunoY.id},
        ),
        400,
        'CAMPO_OBRIGATORIO',
        campo: 'id_professor',
      );
    });

    test('aluno ou professor inexistente -> CAMPO_INVALIDO', () async {
      final t = await criarDoX();
      final url = '/treinos/${t['id_treino']}';
      await esperaErro(
        await chamar(
          'PATCH',
          url,
          identidade: admin,
          corpo: {'id_aluno': 2147483000, 'id_professor': profB.id},
        ),
        400,
        'CAMPO_INVALIDO',
        campo: 'id_aluno',
      );
      await esperaErro(
        await chamar(
          'PATCH',
          url,
          identidade: admin,
          corpo: {'id_aluno': alunoY.id, 'id_professor': 2147483000},
        ),
        400,
        'CAMPO_INVALIDO',
        campo: 'id_professor',
      );
      // Nada mudou.
      final depois = await json(await chamar('GET', url, identidade: admin));
      expect(depois['id_aluno'], alunoX.id);
    });

    test('so o admin troca: professor e aluno recebem 403', () async {
      final t = await criarDoX();
      final url = '/treinos/${t['id_treino']}';
      final corpo = {'id_aluno': alunoY.id, 'id_professor': profB.id};
      await esperaErro(
        await chamar('PATCH', url, identidade: profA, corpo: corpo),
        403,
        'ACESSO_NEGADO',
      );
      await esperaErro(
        await chamar('PATCH', url, identidade: alunoX, corpo: corpo),
        403,
        'ACESSO_NEGADO',
      );
    });

    test('treino livre nao ganha aluno nem professor', () async {
      final livre = await criarLivre();
      await esperaErro(
        await chamar(
          'PATCH',
          '/treinos/${livre['id_treino']}',
          identidade: admin,
          corpo: {'id_aluno': alunoX.id, 'id_professor': profA.id},
        ),
        400,
        'CAMPO_INVALIDO',
        campo: 'id_aluno',
      );
    });

    test(
      'o detalhe e a lista de treinos livres seguem sem aluno e professor',
      () async {
        final livre = await criarLivre();
        expect(livre['aluno_nome'], isNull);
        expect(livre['professor_nome'], isNull);
        final r = await chamar(
          'GET',
          '/treinos/livres/${livre['id_treino']}',
          identidade: alunoX,
        );
        expect((await json(r))['aluno_nome'], isNull);
      },
    );
  });

  group('listar', () {
    test('filtra por id_aluno e respeita o escopo de cada perfil', () async {
      final t = await criarDoX();
      final id = t['id_treino'];

      Future<List<dynamic>> ids(Identidade quem, String query) async {
        final r = await chamar('GET', '/treinos$query', identidade: quem);
        expect(r.statusCode, 200);
        return ((await json(r))['itens'] as List)
            .cast<Map<String, dynamic>>()
            .map((e) => e['id_treino'])
            .toList();
      }

      final q = '?id_aluno=${alunoX.id}&limit=100';
      expect(await ids(admin, q), contains(id));
      expect(await ids(profA, q), contains(id));
      expect(await ids(alunoX, q), contains(id));
      expect(await ids(profB, q), isNot(contains(id)));
      expect(await ids(alunoY, q), isNot(contains(id)));
    });

    test('paginacao devolve limit, offset e total', () async {
      await criarDoX();
      await criarDoX();
      final r = await chamar(
        'GET',
        '/treinos?id_aluno=${alunoX.id}&limit=1&offset=0',
        identidade: admin,
      );
      expect(r.statusCode, 200);
      final corpo = await json(r);
      expect(corpo['itens'], hasLength(1));
      expect(corpo['limit'], 1);
      expect(corpo['offset'], 0);
      expect(corpo['total'], greaterThanOrEqualTo(2));
    });

    test('parametros invalidos -> 400', () async {
      await esperaErro(
        await chamar('GET', '/treinos?limit=0', identidade: admin),
        400,
        'CAMPO_INVALIDO',
        campo: 'limit',
      );
      await esperaErro(
        await chamar('GET', '/treinos?offset=-1', identidade: admin),
        400,
        'CAMPO_INVALIDO',
        campo: 'offset',
      );
      await esperaErro(
        await chamar('GET', '/treinos?id_aluno=abc', identidade: admin),
        400,
        'CAMPO_INVALIDO',
        campo: 'id_aluno',
      );
    });
  });

  group('atualizar', () {
    test('admin edita nome e tipo e mantem os exercicios', () async {
      final t = await criarLivre();
      final nome = nomeNovo();
      final r = await chamar(
        'PATCH',
        '/treinos/${t['id_treino']}',
        identidade: admin,
        corpo: {'nome': nome, 'tipo': 'cardio'},
      );
      expect(r.statusCode, 200);
      final novo = await json(r);
      expect(novo['nome'], nome);
      expect(novo['tipo'], 'cardio');
      expect(novo['exercicios'], hasLength(2));
      expect(novo['id_admin'], admin.id);
    });

    test('exercicios substituem a lista inteira e renumeram a ordem', () async {
      final t = await criarLivre();
      final r = await chamar(
        'PATCH',
        '/treinos/${t['id_treino']}',
        identidade: admin,
        corpo: {
          'exercicios': [item(idEx2), item(idEx1), item(idEx2, series: 5)],
        },
      );
      expect(r.statusCode, 200);
      final ex = ((await json(r))['exercicios'] as List)
          .cast<Map<String, dynamic>>();
      expect(ex.map((e) => e['ordem']), [1, 2, 3]);
      expect(ex.map((e) => e['id_exercicio']), [idEx2, idEx1, idEx2]);
      expect(ex[2]['series'], 5);
    });

    test(
      'professor edita o dele; outro professor, livre e aluno -> 403',
      () async {
        final t = await criarDoX();
        final livre = await criarLivre();
        final corpo = {'nome': nomeNovo()};

        var r = await chamar(
          'PATCH',
          '/treinos/${t['id_treino']}',
          identidade: profA,
          corpo: corpo,
        );
        expect(r.statusCode, 200);
        r = await chamar(
          'PATCH',
          '/treinos/${t['id_treino']}',
          identidade: profB,
          corpo: corpo,
        );
        await esperaErro(r, 403, 'ACESSO_NEGADO');
        r = await chamar(
          'PATCH',
          '/treinos/${livre['id_treino']}',
          identidade: profA,
          corpo: corpo,
        );
        await esperaErro(r, 403, 'ACESSO_NEGADO');
        r = await chamar(
          'PATCH',
          '/treinos/${t['id_treino']}',
          identidade: alunoX,
          corpo: corpo,
        );
        await esperaErro(r, 403, 'ACESSO_NEGADO');
      },
    );

    test('aluno sozinho nao troca (o par vai junto); corpo vazio, nulo e inexistente sao recusados', () async {
      final t = await criarDoX();
      final url = '/treinos/${t['id_treino']}';
      await esperaErro(
        await chamar(
          'PATCH',
          url,
          identidade: admin,
          corpo: {'id_aluno': alunoY.id},
        ),
        400,
        'CAMPO_OBRIGATORIO',
        campo: 'id_professor',
      );
      await esperaErro(
        await chamar('PATCH', url, identidade: admin, corpo: {}),
        400,
        'CAMPO_OBRIGATORIO',
      );
      await esperaErro(
        await chamar('PATCH', url, identidade: admin, corpo: {'nome': null}),
        400,
        'CAMPO_INVALIDO',
        campo: 'nome',
      );
      await esperaErro(
        await chamar(
          'PATCH',
          '/treinos/2147483000',
          identidade: admin,
          corpo: {'nome': nomeNovo()},
        ),
        404,
        'REGISTRO_NAO_ENCONTRADO',
      );
    });

    test('exercicio inexistente na troca nao desfaz a lista atual', () async {
      final t = await criarLivre();
      final r = await chamar(
        'PATCH',
        '/treinos/${t['id_treino']}',
        identidade: admin,
        corpo: {
          'exercicios': [item(2147483000)],
        },
      );
      await esperaErro(
        r,
        400,
        'CAMPO_INVALIDO',
        campo: 'exercicios[0].id_exercicio',
      );
      final depois = await chamar(
        'GET',
        '/treinos/${t['id_treino']}',
        identidade: admin,
      );
      expect((await json(depois))['exercicios'], hasLength(2));
    });
  });

  group('execucoes e historico do aluno', () {
    var seq = 0;

    /// Aluno novo, sem execucoes, para o historico nao depender de outros testes.
    Future<Identidade> alunoNovo() async {
      final n = ++seq;
      final id = await novoAluno(
        '8800001${n.toString().padLeft(4, '0')}',
        'exec$n@treino.test',
      );
      return Identidade(id: id, papel: Papel.aluno);
    }

    Future<int> linhas(int idAluno) async =>
        (await db
                .customSelect(
                  'SELECT COUNT(*)::int AS n FROM historico_treino '
                  'WHERE id_aluno = $idAluno',
                )
                .getSingle())
            .read<int>('n');

    /// Grava uma execucao antiga direto no banco (a API so registra hoje).
    Future<void> execucaoHa(int dias, int idTreino, int idAluno) =>
        db.customStatement(
          'INSERT INTO historico_treino (id_treino, id_aluno, data_execucao) '
          'VALUES (\$1, \$2, CURRENT_DATE - (\$3)::int)',
          [idTreino, idAluno, dias],
        );

    Future<Response> confirmar(Object id, Identidade? quem) =>
        chamar('POST', '/treinos/$id/execucoes', identidade: quem);

    test('aluno confirma um treino livre: 201 com a data de hoje', () async {
      final aluno = await alunoNovo();
      final t = await criarLivre();

      final r = await confirmar(t['id_treino'] as int, aluno);
      expect(r.statusCode, 201);
      final corpo = await json(r);
      expect(corpo['id_treino'], t['id_treino']);
      expect(corpo['treino_nome'], t['nome']);
      expect(corpo['status'], isTrue);
      expect(corpo['id_historico'], isA<int>());

      final hoje = (await db
              .customSelect("SELECT to_char(CURRENT_DATE, 'YYYY-MM-DD') AS d")
              .getSingle())
          .read<String>('d');
      expect(corpo['data_execucao'], hoje);
      expect(await linhas(aluno.id), 1);
    });

    test('aluno confirma um treino personalizado dele', () async {
      final t = await criarDoX();
      final r = await confirmar(t['id_treino'] as int, alunoX);
      expect(r.statusCode, 201);
      expect((await json(r))['id_treino'], t['id_treino']);
    });

    test('confirmar duas vezes no mesmo dia registra duas execucoes', () async {
      final aluno = await alunoNovo();
      final t = await criarLivre();
      expect((await confirmar(t['id_treino'] as int, aluno)).statusCode, 201);
      expect((await confirmar(t['id_treino'] as int, aluno)).statusCode, 201);
      expect(await linhas(aluno.id), 2);
    });

    test('personalizado de outro aluno -> 403; nada e gravado', () async {
      final t = await criarDoX();
      await esperaErro(
        await confirmar(t['id_treino'] as int, alunoY),
        403,
        'ACESSO_NEGADO',
      );
      expect(await linhas(alunoY.id), 0);
    });

    test('admin e professor nao confirmam: 403', () async {
      final t = await criarLivre();
      for (final quem in [admin, profA]) {
        await esperaErro(
          await confirmar(t['id_treino'] as int, quem),
          403,
          'ACESSO_NEGADO',
        );
      }
    });

    test('treino inexistente 404, id invalido 400, sem token 401', () async {
      final aluno = await alunoNovo();
      await esperaErro(
        await confirmar(999999999, aluno),
        404,
        'REGISTRO_NAO_ENCONTRADO',
      );
      await esperaErro(
        await confirmar('abc', aluno),
        400,
        'CAMPO_INVALIDO',
        campo: 'id',
      );
      await esperaErro(await confirmar(1, null), 401, 'TOKEN_INVALIDO');
    });

    test('historico: so as execucoes dele, da mais recente para a mais antiga, '
        'nos ultimos 30 dias', () async {
      final aluno = await alunoNovo();
      final outro = await alunoNovo();
      final a = await criarLivre();
      final b = await criarLivre();

      await execucaoHa(40, a['id_treino'] as int, aluno.id); // fora
      await execucaoHa(30, a['id_treino'] as int, aluno.id); // fora
      await execucaoHa(29, a['id_treino'] as int, aluno.id); // dentro
      await execucaoHa(5, b['id_treino'] as int, aluno.id);
      await execucaoHa(1, a['id_treino'] as int, outro.id); // de outro aluno
      await confirmar(b['id_treino'] as int, aluno); // hoje

      final r = await chamar('GET', '/treinos/historico', identidade: aluno);
      expect(r.statusCode, 200);
      final corpo = await json(r);
      expect(corpo['total'], 3);
      final itens = (corpo['itens'] as List).cast<Map<String, dynamic>>();
      expect(itens.map((e) => e['treino_nome']), [
        b['nome'],
        b['nome'],
        a['nome'],
      ]);
      final datas = itens.map((e) => e['data_execucao'] as String).toList();
      expect(datas, [...datas]..sort((x, y) => y.compareTo(x)));
      expect(itens.every((e) => e['status'] == true), isTrue);
      expect(itens.first.keys, containsAll([
        'id_historico',
        'id_treino',
        'treino_nome',
        'data_execucao',
        'status',
      ]));
    });

    test('historico pagina e o total e da janela inteira', () async {
      final aluno = await alunoNovo();
      final t = await criarLivre();
      for (final dias in [0, 1, 2]) {
        await execucaoHa(dias, t['id_treino'] as int, aluno.id);
      }

      final r = await chamar(
        'GET',
        '/treinos/historico?limit=2&offset=1',
        identidade: aluno,
      );
      final corpo = await json(r);
      expect(corpo['total'], 3);
      expect(corpo['limit'], 2);
      expect(corpo['offset'], 1);
      expect((corpo['itens'] as List), hasLength(2));
    });

    test('historico vazio devolve lista vazia', () async {
      final aluno = await alunoNovo();
      final corpo = await json(
        await chamar('GET', '/treinos/historico', identidade: aluno),
      );
      expect(corpo['itens'], isEmpty);
      expect(corpo['total'], 0);
    });

    test('historico professor le apenas alunos com vinculo ativo', () async {
      final aluno = await alunoNovo();
      await db.customStatement(
        'INSERT INTO vinculo_professor_aluno (id_professor, id_aluno) VALUES (\$1, \$2)',
        [profA.id, aluno.id],
      );
      final rota = '/treinos/historico?id_aluno=${aluno.id}';
      final proprio = await criar(profA, extra: {'id_aluno': aluno.id});
      final outro = await criar(
        admin,
        extra: {'id_aluno': aluno.id, 'id_professor': profB.id},
      );
      final livre = await criarLivre();
      for (final treino in [proprio, outro, livre]) {
        final resposta = await chamar(
          'POST',
          '/treinos/${treino['id_treino']}/execucoes',
          identidade: aluno,
        );
        expect(resposta.statusCode, 201);
      }
      final resposta = await chamar('GET', rota, identidade: profA);
      expect(resposta.statusCode, 200);
      final pagina = await json(resposta);
      expect(pagina['total'], 2);
      final itens = (pagina['itens'] as List).cast<Map<String, dynamic>>();
      expect(
        itens.map((e) => e['id_treino']),
        unorderedEquals([proprio['id_treino'], livre['id_treino']]),
      );
      expect((await chamar('GET', rota, identidade: profB)).statusCode, 403);
      expect((await chamar('GET', rota, identidade: alunoY)).statusCode, 403);
      expect(
        (await chamar(
          'GET',
          '/treinos/historico?id_aluno=$idAlunoZ',
          identidade: profA,
        )).statusCode,
        403,
      );
    });

    test('historico: admin e professor 403, sem token 401, limit invalido 400',
        () async {
      for (final quem in [admin, profA]) {
        await esperaErro(
          await chamar('GET', '/treinos/historico', identidade: quem),
          403,
          'ACESSO_NEGADO',
        );
      }
      await esperaErro(
        await chamar('GET', '/treinos/historico'),
        401,
        'TOKEN_INVALIDO',
      );
      final aluno = await alunoNovo();
      await esperaErro(
        await chamar('GET', '/treinos/historico?limit=0', identidade: aluno),
        400,
        'CAMPO_INVALIDO',
        campo: 'limit',
      );
    });

    test('treino com execucao continua sem poder ser excluido (409)', () async {
      final aluno = await alunoNovo();
      final t = await criarLivre();
      await confirmar(t['id_treino'] as int, aluno);
      await esperaErro(
        await chamar(
          'DELETE',
          '/treinos/${t['id_treino']}',
          identidade: admin,
        ),
        409,
        'REGISTRO_EM_USO',
      );
    });
  });

  group('excluir', () {
    test('admin exclui; os exercicios do treino saem em cascata', () async {
      final t = await criarLivre();
      final id = t['id_treino'];
      final r = await chamar('DELETE', '/treinos/$id', identidade: admin);
      expect(r.statusCode, 204);
      await esperaErro(
        await chamar('GET', '/treinos/$id', identidade: admin),
        404,
        'REGISTRO_NAO_ENCONTRADO',
      );
      final restos = await db
          .customSelect('SELECT 1 FROM treino_exercicio WHERE id_treino = $id')
          .get();
      expect(restos, isEmpty);
    });

    test(
      'professor exclui o dele; livre, outro professor e aluno -> 403',
      () async {
        final dele = await criarDoX();
        final livre = await criarLivre();
        final outro = await criarDoX();

        expect(
          (await chamar(
            'DELETE',
            '/treinos/${dele['id_treino']}',
            identidade: profA,
          )).statusCode,
          204,
        );
        await esperaErro(
          await chamar(
            'DELETE',
            '/treinos/${livre['id_treino']}',
            identidade: profA,
          ),
          403,
          'ACESSO_NEGADO',
        );
        await esperaErro(
          await chamar(
            'DELETE',
            '/treinos/${outro['id_treino']}',
            identidade: profB,
          ),
          403,
          'ACESSO_NEGADO',
        );
        await esperaErro(
          await chamar(
            'DELETE',
            '/treinos/${outro['id_treino']}',
            identidade: alunoX,
          ),
          403,
          'ACESSO_NEGADO',
        );
      },
    );

    test('treino com execucao em historico_treino -> 409 REGISTRO_EM_USO', () async {
      final t = await criarDoX();
      final id = t['id_treino'];
      await db.customStatement(
        'INSERT INTO historico_treino (id_treino, id_aluno) VALUES (\$1, \$2)',
        [id, alunoX.id],
      );
      await esperaErro(
        await chamar('DELETE', '/treinos/$id', identidade: admin),
        409,
        'REGISTRO_EM_USO',
      );
      final ainda = await chamar('GET', '/treinos/$id', identidade: admin);
      expect(ainda.statusCode, 200);
    });

    test('404 inexistente', () async {
      await esperaErro(
        await chamar('DELETE', '/treinos/2147483000', identidade: admin),
        404,
        'REGISTRO_NAO_ENCONTRADO',
      );
    });
  });
}
