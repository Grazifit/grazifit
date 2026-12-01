import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/core/network/mensagem_erro.dart';
import 'package:grazifit_app/features/inicio/data/admin_repository.dart';
import 'package:grazifit_app/features/vinculos/data/vinculos_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> vinculoJson(
  int id,
  String aluno, {
  int idAluno = 9,
  String professor = 'Marina Alves',
  bool ativo = true,
  String? ultimaAvaliacao,
}) => {
  'id_vinculo': id,
  'id_professor': 4,
  'professor_nome': professor,
  'id_aluno': idAluno,
  'aluno_nome': aluno,
  'data_inicio': '2026-03-10',
  'data_fim': ativo ? null : '2026-11-30',
  'status': ativo,
  'ultima_avaliacao': ultimaAvaliacao,
};

void main() {
  late List<http.Request> pedidos;

  VinculosRepositoryHttp repositorio(
    http.Response Function(http.Request) responder,
  ) => VinculosRepositoryHttp(
    ApiClient(
      baseUrl: 'http://api.teste',
      client: MockClient((request) async {
        pedidos.add(request);
        return responder(request);
      }),
    ),
  );

  http.Response json(Object corpo, [int status = 200]) =>
      http.Response(jsonEncode(corpo), status);

  setUp(() => pedidos = []);

  group('Meus alunos', () {
    test(
      'envia status=ativo e a busca, e devolve o que a API listou',
      () async {
        final lista = await repositorio(
          (_) => json({
            'itens': [vinculoJson(1, 'Ana Lima'), vinculoJson(2, 'Bruno Reis')],
            'limit': 100,
            'offset': 0,
            'total': 2,
          }),
        ).listarMeusAlunos(busca: 'an');

        expect(lista.map((v) => v.alunoNome), ['Ana Lima', 'Bruno Reis']);
        final pedido = pedidos.single;
        expect(pedido.method, 'GET');
        expect(pedido.url.path, '/vinculos');
        expect(pedido.url.queryParameters['status'], 'ativo');
        expect(pedido.url.queryParameters['busca'], 'an');
      },
    );

    test('junta as páginas até o total', () async {
      final lista = await repositorio((r) {
        final offset = int.parse(r.url.queryParameters['offset']!);
        return json({
          'itens': [vinculoJson(offset + 1, 'Aluno ${offset + 1}')],
          'limit': 100,
          'offset': offset,
          'total': 2,
        });
      }).listarMeusAlunos();

      expect(lista, hasLength(2));
      expect(pedidos.map((p) => p.url.queryParameters['offset']), ['0', '1']);
      expect(pedidos.first.url.queryParameters.containsKey('busca'), isFalse);
    });
  });

  test('admin lista por situação, busca e página', () async {
    final pagina =
        await repositorio(
          (_) => json({
            'itens': [vinculoJson(3, 'Caio', ativo: false)],
            'limit': 10,
            'offset': 10,
            'total': 11,
          }),
        ).listar(
          status: StatusVinculo.encerrado,
          busca: 'ca',
          limit: 10,
          offset: 10,
        );

    expect(pagina.total, 11);
    expect(pagina.itens.single.dataFim, '2026-11-30');
    expect(pedidos.single.url.queryParameters, {
      'status': 'encerrado',
      'busca': 'ca',
      'limit': '10',
      'offset': '10',
    });
  });

  test('professor cria o vínculo enviando só id_aluno', () async {
    final criado = await repositorio(
      (_) => json(vinculoJson(5, 'Carla Nunes'), 201),
    ).criar(idAluno: 9);

    expect(criado.idVinculo, 5);
    expect(pedidos.single.method, 'POST');
    expect(pedidos.single.url.path, '/vinculos');
    expect(jsonDecode(pedidos.single.body), {'id_aluno': 9});
  });

  test('admin cria o vínculo com aluno e professor', () async {
    await repositorio((_) => json(vinculoJson(5, 'Carla Nunes'), 201))
        .criar(idAluno: 9, idProfessor: 4);

    expect(jsonDecode(pedidos.single.body), {'id_aluno': 9, 'id_professor': 4});
  });

  test('aluno já vinculado sobe VINCULO_JA_ATIVO com texto próprio', () async {
    final erro = await repositorio(
      (_) => json({
        'codigo': 'VINCULO_JA_ATIVO',
        'mensagem': 'x',
        'campo': 'id_aluno',
      }, 409),
    ).criar(idAluno: 9).then<ApiException?>((_) => null, onError: (e) => e);

    expect(erro!.codigo, 'VINCULO_JA_ATIVO');
    expect(
      mensagemDoErroVinculo(erro),
      'Este aluno já tem um professor vinculado.',
    );
  });

  test('encerrar chama POST /vinculos/<id>/encerrar', () async {
    final encerrado = await repositorio(
      (_) => json(vinculoJson(7, 'Ana Lima', ativo: false)),
    ).encerrar(7);

    expect(encerrado.status, isFalse);
    expect(pedidos.single.method, 'POST');
    expect(pedidos.single.url.path, '/vinculos/7/encerrar');
  });

  test('disponíveis envia a busca e lê id e nome', () async {
    final pagina = await repositorio(
      (_) => json({
        'itens': [
          {'id_aluno': 9, 'nome': 'Carla Nunes'},
        ],
        'limit': 20,
        'offset': 0,
        'total': 1,
      }),
    ).disponiveis(busca: 'car');

    expect(pagina.itens.single.nome, 'Carla Nunes');
    expect(pedidos.single.url.path, '/vinculos/disponiveis');
    expect(pedidos.single.url.queryParameters['busca'], 'car');
  });

  test('inativos lê dias_sem_acesso nulo como nunca acessou', () async {
    final lista = await repositorio(
      (_) => json({
        'itens': [
          {'id_aluno': 1, 'nome': 'Ana', 'dias_sem_acesso': null},
          {'id_aluno': 2, 'nome': 'Bia', 'dias_sem_acesso': 45},
        ],
        'limit': 100,
        'offset': 0,
        'total': 2,
      }),
    ).listarInativos();

    expect(pedidos.single.url.path, '/vinculos/inativos');
    expect(lista.map((a) => a.diasSemAcesso), [null, 45]);
  });

  test(
    'detalhe lê GET /vinculos/alunos/<id> sem contadores de treino',
    () async {
      final aluno = await repositorio(
        (_) => json({
          'id_aluno': 5,
          'nome': 'Ana Lima',
          'restricao_medica': 'Asma',
          'observacao_saude': null,
          'vinculo_desde': '2026-03-10',
          'ultima_avaliacao': '2026-11-02',
          'imc': 24.5,
          'ultimo_peso': 70.5,
          'ultima_altura': 1.7,
        }),
      ).detalhe(5);

      expect(pedidos.single.url.path, '/vinculos/alunos/5');
      expect(aluno.vinculoDesde, '2026-03-10');
      expect(aluno.restricaoMedica, 'Asma');
      expect(aluno.toJson().keys, isNot(contains('total_treinos')));
      expect(aluno.toJson().keys, isNot(contains('execucoes_30_dias')));
    },
  );

  group('textos de erro do vínculo', () {
    ApiException erro(String codigo, {String? campo}) =>
        ApiException(statusCode: 400, codigo: codigo, campo: campo);

    test('cada código tem texto próprio', () {
      expect(
        mensagemDoErroVinculo(erro('REGISTRO_EM_USO')),
        'Este vínculo já foi encerrado.',
      );
      expect(
        mensagemDoErroVinculo(
          erro('REGISTRO_NAO_ENCONTRADO', campo: 'id_aluno'),
        ),
        'Aluno não encontrado ou inativo.',
      );
      expect(
        mensagemDoErroVinculo(erro('REGISTRO_NAO_ENCONTRADO')),
        'Vínculo não encontrado.',
      );
      expect(
        mensagemDoErroVinculo(erro('PROFESSOR_NAO_ENCONTRADO')),
        'Professor não encontrado ou inativo.',
      );
      expect(
        mensagemDoErroVinculo(erro('ACESSO_NEGADO')),
        'Você não tem permissão para esta ação.',
      );
    });
  });

  test(
    'lista de alunos do admin traz o professor do vínculo no complemento',
    () async {
      final admin = AdminRepositoryHttp(
        ApiClient(
          baseUrl: 'http://api.teste',
          client: MockClient(
            (_) async => json({
              'itens': [
                {
                  'id_aluno': 1,
                  'nome': 'Ana Lima',
                  'status': true,
                  'professor_nome': 'Marina Alves',
                },
                {
                  'id_aluno': 2,
                  'nome': 'Bruno Reis',
                  'status': true,
                  'professor_nome': null,
                },
              ],
              'limit': 10,
              'offset': 0,
              'total': 2,
            }),
          ),
        ),
      );

      final dados = await admin.buscarUsuarios();

      expect(dados.alunos.map((a) => a.complemento), ['Marina Alves', '']);
    },
  );
}
