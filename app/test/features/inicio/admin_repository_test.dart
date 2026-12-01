import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/aulas/data/aula_avulsa_admin_data.dart';
import 'package:grazifit_app/features/inicio/data/admin_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('buscarInicio sincroniza a recorrência de hoje antes de ler o painel',
      () async {
    final requisicoes = <String>[];
    final repositorio = AdminRepositoryHttp(ApiClient(
      baseUrl: 'http://api.teste',
      client: MockClient((request) async {
        requisicoes.add('${request.method} ${request.url.path}');
        if (request.method == 'POST') {
          final hoje = DateTime.now();
          final esperado = '${hoje.year.toString().padLeft(4, '0')}-'
              '${hoje.month.toString().padLeft(2, '0')}-'
              '${hoje.day.toString().padLeft(2, '0')}';
          expect(jsonDecode(request.body), {'data': esperado});
          return http.Response('', 204);
        }
        return http.Response(
          jsonEncode({
            'data': '2026-12-01',
            'aulas_hoje': 1,
            'ocupacao_percentual': 0,
            'pessoas_inativas': 0,
            'aulas': [
              {
                'id_aula': 7,
                'hora_inicio': '08:00',
                'hora_fim': '09:00',
                'categoria': 'pilates',
                'tipo': 'coletiva',
                'professor': 'Ana',
                'vagas_ocupadas': 0,
                'vagas_maximas': 10,
              },
            ],
          }),
          200,
        );
      }),
    ));

    final inicio = await repositorio.buscarInicio();

    expect(requisicoes, ['POST /aulas/gerar-recorrencias', 'GET /inicio']);
    expect(inicio.aulasHoje, 1);
    expect(inicio.aulas.single.professor, 'Ana');
  });

  test('buscarAulas sincroniza a recorrência antes de carregar o dia', () async {
    final requisicoes = <String>[];
    final repositorio = AdminRepositoryHttp(ApiClient(
      baseUrl: 'http://api.teste',
      client: MockClient((request) async {
        requisicoes.add('${request.method} ${request.url.path}');
        if (request.method == 'POST') {
          expect(jsonDecode(request.body), {'data': '2026-11-30'});
          return http.Response('', 204);
        }
        expect(request.url.queryParameters['data'], '2026-11-30');
        return http.Response(
          jsonEncode({
            'itens': [
              {
                'id_aula': 7,
                'id_cronograma': 3,
                'hora_inicio': '08:00',
                'hora_fim': '09:00',
                'categoria': 'pilates',
                'tipo': 'coletiva',
                'vagas_ocupadas': 0,
                'vagas_maxima': 10,
                'status': true,
              },
              {
                'id_aula': 8,
                'id_cronograma': null,
                'hora_inicio': '10:00',
                'hora_fim': '11:00',
                'categoria': 'funcional',
                'tipo': 'coletiva',
                'vagas_ocupadas': 2,
                'vagas_maxima': 10,
                'status': true,
              },
            ],
          }),
          200,
        );
      }),
    ));

    final aulas = await repositorio.buscarAulas(DateTime(2026, 11, 30));

    expect(requisicoes, ['POST /aulas/gerar-recorrencias', 'GET /aulas']);
    expect(aulas.map((aula) => aula.id), [7, 8]);
    expect(aulas.first.resumoVagas, '0 de 10 vagas');
  });

  test('buscarUsuarios guarda o id_aluno e a situacao de cada aluno', () async {
    http.Request? enviada;
    final repositorio = AdminRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async {
          enviada = request;
          return http.Response(
            jsonEncode({
              'itens': [
                {
                  'id_aluno': 7,
                  'nome': 'Ana Souza',
                  'email': 'ana@exemplo.com',
                  'telefone': '45999990000',
                  'status': true,
                },
                {
                  'id_aluno': 9,
                  'nome': 'Bruno Lima',
                  'email': 'bruno@exemplo.com',
                  'telefone': '45988880000',
                  'status': false,
                },
              ],
            }),
            200,
          );
        }),
      ),
    );

    final dados = await repositorio.buscarUsuarios();

    expect(enviada!.url.path, '/aluno');
    expect(dados.alunos.map((a) => a.id), [7, 9]);
    expect(dados.alunos.map((a) => a.ativo), [true, false]);
    expect(dados.alunos.map((a) => a.status), ['Ativo', 'Inativo']);
  });
  test('buscarUsuarios pede limit 10 e offset da página, sem status', () async {
    final consultas = <Map<String, String>>[];
    final repositorio = AdminRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async {
          consultas.add(request.url.queryParameters);
          return http.Response(jsonEncode({'itens': [], 'total': 25}), 200);
        }),
      ),
    );

    await repositorio.buscarUsuarios();
    await repositorio.buscarUsuarios(pagina: 3);

    expect(consultas[0], {'limit': '10', 'offset': '0'});
    expect(consultas[1], {'limit': '10', 'offset': '20'});
  });

  test('buscarUsuarios envia status conforme o filtro (CA-22)', () async {
    final consultas = <Map<String, String>>[];
    final repositorio = AdminRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async {
          consultas.add(request.url.queryParameters);
          return http.Response(jsonEncode({'itens': [], 'total': 0}), 200);
        }),
      ),
    );

    await repositorio.buscarUsuarios(ativo: true);
    await repositorio.buscarUsuarios(pagina: 2, ativo: false);

    expect(consultas[0], {'limit': '10', 'offset': '0', 'status': 'ativo'});
    expect(consultas[1], {'limit': '10', 'offset': '10', 'status': 'inativo'});
  });

  test('buscarUsuarios lê o total da resposta', () async {
    final repositorio = AdminRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'itens': [
                {'id_aluno': 1, 'nome': 'Ana', 'status': true},
              ],
              'total': 23,
            }),
            200,
          );
        }),
      ),
    );

    final dados = await repositorio.buscarUsuarios();

    expect(dados.alunos, hasLength(1));
    expect(dados.total, 23);
  });

  test('sem total na resposta, o total vale o tamanho da lista', () async {
    final repositorio = AdminRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'itens': [
                {'id_aluno': 1, 'nome': 'Ana', 'status': true},
                {'id_aluno': 2, 'nome': 'Bia', 'status': true},
              ],
            }),
            200,
          );
        }),
      ),
    );

    final dados = await repositorio.buscarUsuarios();

    expect(dados.total, 2);
  });

  test('buscarProfessores pede GET /professor com limit, offset e status',
      () async {
    final enviadas = <Uri>[];
    final repositorio = AdminRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async {
          enviadas.add(request.url);
          return http.Response(jsonEncode({'itens': [], 'total': 0}), 200);
        }),
      ),
    );

    await repositorio.buscarProfessores(ativo: true);
    await repositorio.buscarProfessores(pagina: 3, ativo: false);

    expect(enviadas.map((u) => u.path), ['/professor', '/professor']);
    expect(enviadas[0].queryParameters,
        {'limit': '10', 'offset': '0', 'status': 'ativo'});
    expect(enviadas[1].queryParameters,
        {'limit': '10', 'offset': '20', 'status': 'inativo'});
  });

  test('buscarProfessores lê id_professor, situação e total', () async {
    final repositorio = AdminRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'itens': [
                {
                  'id_professor': 4,
                  'nome': 'Marina Alves',
                  'email': 'marina@exemplo.com',
                  'telefone': '45999990000',
                  'status': true,
                },
                {
                  'id_professor': 8,
                  'nome': 'Paulo Reis',
                  'email': 'paulo@exemplo.com',
                  'telefone': '45988880000',
                  'status': false,
                },
              ],
              'limit': 10,
              'offset': 0,
              'total': 31,
            }),
            200,
          );
        }),
      ),
    );

    final dados = await repositorio.buscarProfessores();

    expect(dados.alunos, isEmpty);
    expect(dados.professores.map((p) => p.id), [4, 8]);
    expect(dados.professores.map((p) => p.nome), ['Marina Alves', 'Paulo Reis']);
    expect(dados.professores.map((p) => p.status), ['Ativo', 'Inativo']);
    expect(dados.professores.map((p) => p.complemento), ['', '']);
    expect(dados.total, 31);
  });

  test('buscarProfessoresAtivos pede GET /professor ativos e lê id e nome',
      () async {
    http.Request? enviada;
    final repositorio = AdminRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async {
          enviada = request;
          return http.Response(
            jsonEncode({
              'itens': [
                {
                  'id_professor': 4,
                  'nome': 'Carla Dias',
                  'email': 'carla@exemplo.com',
                  'telefone': '45999990000',
                  'status': true,
                },
                {
                  'id_professor': 2,
                  'nome': 'Diego Reis',
                  'email': 'diego@exemplo.com',
                  'telefone': '45988880000',
                  'status': true,
                },
              ],
              'limit': 100,
              'offset': 0,
              'total': 2,
            }),
            200,
          );
        }),
      ),
    );

    final professores = await repositorio.buscarProfessoresAtivos();

    expect(enviada!.method, 'GET');
    expect(enviada!.url.path, '/professor');
    expect(enviada!.url.queryParameters,
        {'status': 'ativo', 'limit': '100', 'offset': '0'});
    expect(professores.map((p) => p.id), [4, 2]);
    expect(professores.map((p) => p.nome), ['Carla Dias', 'Diego Reis']);
  });

  test('criarAula envia POST /aulas com data AAAA-MM-DD e horas HH:MM',
      () async {
    http.Request? enviada;
    final repositorio = AdminRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async {
          enviada = request;
          return http.Response(jsonEncode({'id_aula': 10}), 201);
        }),
      ),
    );

    await repositorio.criarAula(
      NovaAulaAvulsaAdmin(
        data: DateTime(2026, 12, 3),
        horaInicio: '07:30',
        horaFim: '08:15',
        professorId: 4,
        tipo: TipoAulaAvulsaAdmin.experimental,
        categoria: 'pilates',
        vagasMaxima: 12,
      ),
    );

    expect(enviada!.method, 'POST');
    expect(enviada!.url.path, '/aulas');
    expect(jsonDecode(enviada!.body), {
      'id_professor': 4,
      'data': '2026-12-03',
      'hora_inicio': '07:30',
      'hora_fim': '08:15',
      'tipo': 'experimental',
      'categoria': 'pilates',
      'vagas_maxima': 12,
    });
  });

  test('criarAula recusada repassa o código de erro do backend', () async {
    final repositorio = AdminRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async => http.Response(
              jsonEncode({
                'codigo': 'HORARIO_CONFLITANTE',
                'mensagem': 'uq_aula_professor_horario',
              }),
              409,
            )),
      ),
    );

    await expectLater(
      repositorio.criarAula(
        NovaAulaAvulsaAdmin(
          data: DateTime(2026, 12, 3),
          horaInicio: '07:30',
          horaFim: '08:15',
          professorId: 4,
          tipo: TipoAulaAvulsaAdmin.emGrupo,
          categoria: 'danca',
          vagasMaxima: 10,
        ),
      ),
      throwsA(isA<ApiException>()
          .having((e) => e.codigo, 'codigo', 'HORARIO_CONFLITANTE')),
    );
  });
}
