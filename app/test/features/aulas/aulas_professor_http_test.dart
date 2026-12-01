import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/aulas/data/aulas_professor_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared/dtos/aula_serializer.dart' show dataParaJson;

AulasProfessorRepositoryHttp _repo(
  http.Response Function(http.Request) resposta, [
  void Function(http.Request)? aoEnviar,
]) => AulasProfessorRepositoryHttp(
  ApiClient(
    baseUrl: 'http://api.teste',
    client: MockClient((request) async {
      aoEnviar?.call(request);
      return resposta(request);
    }),
  ),
  () => 2,
);

Map<String, dynamic> _aulaJson({
  bool status = true,
  String? dataCancelamento,
}) => {
  'id_aula': 5,
  'id_professor': 2,
  'professor': 'Carla Dias',
  'id_cronograma': null,
  'data': '2026-11-29',
  'hora_inicio': '07:00',
  'hora_fim': '08:00',
  'tipo': 'coletiva',
  'categoria': 'pilates',
  'vagas_maxima': 8,
  'vagas_ocupadas': 3,
  'vagas_livres': 5,
  'status': status,
  'data_cancelamento': dataCancelamento,
  'cancelado_por': null,
};

void main() {
  test('agendaDoDia pede as aulas de hoje do professor logado', () async {
    final enviados = <http.Request>[];
    final agenda = await _repo(
      (_) => http.Response(
        jsonEncode({
          'itens': [_aulaJson()..['id_cronograma'] = 12],
          'limit': 100,
          'offset': 0,
          'total': 1,
        }),
        200,
      ),
      enviados.add,
    ).agendaDoDia();

    expect(enviados.map((r) => r.method), ['POST', 'GET']);
    expect(enviados.first.url.path, '/aulas/gerar-recorrencias');
    expect(jsonDecode(enviados.first.body), {
      'data': dataParaJson(DateTime.now()),
    });
    final enviado = enviados.last;
    expect(enviado.url.path, '/aulas');
    expect(enviado.url.queryParameters['data'], dataParaJson(DateTime.now()));
    expect(enviado.url.queryParameters['idProfessor'], '2');
    expect(enviado.url.queryParameters['limit'], '100');
    expect(enviado.url.queryParameters['offset'], '0');
    expect(agenda.aulas.single.idAula, 5);
    expect(agenda.aulas.single.idCronograma, 12);
    expect(agenda.aulas.single.horario, '07:00 - 08:00');
    expect(agenda.aulas.single.modalidade, 'Pilates');
    expect(agenda.aulas.single.tipo, 'Em grupo');
    expect(agenda.aulas.single.professor, 'Carla Dias');
    expect(agenda.aulas.single.vagasOcupadas, 3);
    expect(agenda.aulas.single.vagasTotais, 8);
  });

  test('aula cancelada guarda a data do cancelamento no dia local', () async {
    final agenda = await _repo(
      (_) => http.Response(
        jsonEncode({
          'itens': [
            _aulaJson(
              status: false,
              dataCancelamento: '2026-11-30T02:30:00.000Z',
            ),
          ],
          'total': 1,
        }),
        200,
      ),
    ).agendaDoDia();

    final aula = agenda.aulas.single;
    expect(aula.cancelada, isTrue);
    expect(
      aula.dataCancelamento,
      dataParaJson(DateTime.parse('2026-11-30T02:30:00.000Z').toLocal()),
    );
  });

  test(
    'detalhe junta a aula e os alunos agendados com o id do agendamento',
    () async {
      final enviados = <String>[];
      final detalhe = await _repo((r) {
        enviados.add('${r.method} ${r.url.path}?${r.url.query}');
        if (r.url.path == '/aulas/5') {
          return http.Response(jsonEncode(_aulaJson()), 200);
        }
        return http.Response(
          jsonEncode({
            'itens': [
              {
                'id_agendamento': 10,
                'id_aluno': 7,
                'nome_aluno': 'Ana Lima',
                'status': 'agendado',
              },
              {
                'id_agendamento': 11,
                'id_aluno': 8,
                'nome_aluno': 'Bruno Melo',
                'status': 'presente',
              },
            ],
            'limit': 100,
            'offset': 0,
            'total': 2,
          }),
          200,
        );
      }).detalhe(5);

      expect(enviados, contains('GET /aulas/5?'));
      expect(enviados, contains('GET /aulas/5/agendamentos?limit=100&offset=0'));
      expect(detalhe.totalAlunos, 2);
      expect(detalhe.aula.idAula, 5);
      expect(detalhe.data, '2026-11-29');
      expect(detalhe.alunos.map((a) => a.nome), ['Ana Lima', 'Bruno Melo']);
      expect(detalhe.alunos.first.idAgendamento, 10);
      expect(detalhe.alunos.last.presenca, isTrue);
      expect(detalhe.alunos.first.presenca, isNull);
    },
  );

  test(
    'detalhe de aula de outro professor falha com a recusa do backend',
    () async {
      await expectLater(
        _repo((r) {
          if (r.url.path == '/aulas/5') {
            return http.Response(jsonEncode(_aulaJson()), 200);
          }
          return http.Response(
            jsonEncode({
              'codigo': 'ACESSO_NEGADO',
              'mensagem': 'Acesso negado.',
            }),
            403,
          );
        }).detalhe(5),
        throwsA(
          isA<ApiException>()
              .having((e) => e.status, 'status', 403)
              .having((e) => e.codigo, 'codigo', 'ACESSO_NEGADO'),
        ),
      );
    },
  );

  test('agendaDoDia lê todas as páginas quando há mais de 100 aulas', () async {
    final offsets = <String>[];
    final agenda = await _repo((r) {
      if (r.method == 'POST') return http.Response('', 204);
      final offset = int.parse(r.url.queryParameters['offset']!);
      offsets.add(r.url.queryParameters['offset']!);
      final quantidade = offset == 0 ? 100 : 1;
      return http.Response(
        jsonEncode({
          'itens': [
            for (var i = 0; i < quantidade; i++)
              _aulaJson()..['id_aula'] = offset + i + 1,
          ],
          'limit': 100,
          'offset': offset,
          'total': 101,
        }),
        200,
      );
    }).agendaDoDia();

    expect(offsets, ['0', '100']);
    expect(agenda.aulas, hasLength(101));
    expect(agenda.aulas.last.idAula, 101);
  });

  test('detalhe lê todos os agendados quando há mais de 100', () async {
    final detalhe = await _repo((r) {
      if (r.url.path == '/aulas/5') {
        return http.Response(jsonEncode(_aulaJson()), 200);
      }
      final offset = int.parse(r.url.queryParameters['offset']!);
      final quantidade = offset == 0 ? 100 : 50;
      return http.Response(
        jsonEncode({
          'itens': [
            for (var i = 0; i < quantidade; i++)
              {
                'id_agendamento': offset + i + 1,
                'id_aluno': offset + i + 1,
                'nome_aluno': 'Aluno ${offset + i + 1}',
                'status': 'agendado',
              },
          ],
          'limit': 100,
          'offset': offset,
          'total': 150,
        }),
        200,
      );
    }).detalhe(5);

    expect(detalhe.alunos, hasLength(150));
    expect(detalhe.alunos.last.idAgendamento, 150);
    expect(detalhe.totalAlunos, 150);
  });

  test('agenda com total inconsistente vira RESPOSTA_INVALIDA', () async {
    await expectLater(
      _repo((_) => http.Response(jsonEncode({'itens': []}), 200)).agendaDoDia(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.codigo,
          'codigo',
          'RESPOSTA_INVALIDA',
        ),
      ),
    );
  });

  test('cancelamento com data malformada cai em RESPOSTA_INVALIDA', () async {
    await expectLater(
      _repo(
        (_) => http.Response(
          jsonEncode({
            'itens': [_aulaJson(status: false, dataCancelamento: 'nao-e-data')],
            'limit': 100,
            'offset': 0,
            'total': 1,
          }),
          200,
        ),
      ).agendaDoDia(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.codigo,
          'codigo',
          'RESPOSTA_INVALIDA',
        ),
      ),
    );
  });

  test('cancelar envia POST da aula e aceita a resposta', () async {
    late http.Request enviado;
    await _repo(
      (_) => http.Response(jsonEncode(_aulaJson(status: false)), 200),
      (r) => enviado = r,
    ).cancelar(5);

    expect(enviado.method, 'POST');
    expect(enviado.url.path, '/aulas/5/cancelar');
  });

  test('cancelar expõe o código de erro do backend', () async {
    await expectLater(
      _repo(
        (_) => http.Response(
          jsonEncode({'codigo': 'AULA_DATA_PASSADA', 'mensagem': 'x'}),
          422,
        ),
      ).cancelar(5),
      throwsA(
        isA<ApiException>().having(
          (e) => e.codigo,
          'codigo',
          'AULA_DATA_PASSADA',
        ),
      ),
    );
  });

  test('encerrarChamada envia a lista completa de presenças', () async {
    late http.Request enviado;
    await _repo(
      (_) => http.Response(jsonEncode({'itens': []}), 200),
      (r) => enviado = r,
    ).encerrarChamada(5, {10: true, 11: false});

    expect(enviado.method, 'PATCH');
    expect(enviado.url.path, '/aulas/5/chamada');
    expect(jsonDecode(enviado.body), [
      {'id': 10, 'status': 'presente'},
      {'id': 11, 'status': 'faltou'},
    ]);
  });

  test('corrigirPresenca envia só o aluno corrigido', () async {
    late http.Request enviado;
    await _repo(
      (_) => http.Response(jsonEncode({'itens': []}), 200),
      (r) => enviado = r,
    ).corrigirPresenca(5, 11, presente: true);

    expect(jsonDecode(enviado.body), [
      {'id': 11, 'status': 'presente'},
    ]);
  });

  test('encerrarChamada com aula cancelada expõe AULA_INATIVA', () async {
    await expectLater(
      _repo(
        (_) => http.Response(
          jsonEncode({'codigo': 'AULA_INATIVA', 'mensagem': 'x'}),
          422,
        ),
      ).encerrarChamada(5, {10: true}),
      throwsA(
        isA<ApiException>().having((e) => e.codigo, 'codigo', 'AULA_INATIVA'),
      ),
    );
  });
}
