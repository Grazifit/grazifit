import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/agendamentos/data/agenda_repository_http.dart';
import 'package:grazifit_app/features/agendamentos/data/agendamento.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

AgendaRepositoryHttp _repo(
  http.Response Function(http.Request) resposta, [
  void Function(http.Request)? aoEnviar,
]) => AgendaRepositoryHttp(
  ApiClient(
    baseUrl: 'http://api.teste',
    client: MockClient((request) async {
      aoEnviar?.call(request);
      return resposta(request);
    }),
  ),
);

Map<String, dynamic> _aulaJson({int status = 1}) => {
  'id_aula': 5,
  'id_professor': 2,
  'id_cronograma': null,
  'data': '2026-11-29',
  'hora_inicio': '07:00',
  'hora_fim': '08:00',
  'tipo': 'coletiva',
  'categoria': 'pilates',
  'vagas_maxima': 8,
  'vagas_ocupadas': 8,
  'vagas_livres': 0,
  'status': status == 1,
  'data_cancelamento': null,
  'cancelado_por': null,
};

void main() {
  test('buscarAulas envia o dia e a categoria e lê o status da aula', () async {
    late http.Request enviado;
    final aulas = await _repo(
      (_) => http.Response(
        jsonEncode({
          'itens': [_aulaJson()],
        }),
        200,
      ),
      (r) => enviado = r,
    ).buscarAulas(data: DateTime(2026, 11, 29), categoria: 'pilates');

    expect(enviado.method, 'GET');
    expect(enviado.url.path, '/aulas');
    expect(enviado.url.queryParameters['data'], '2026-11-29');
    expect(enviado.url.queryParameters['categoria'], 'pilates');
    expect(aulas.single.id, 5);
    expect(aulas.single.rotuloCategoria, 'Pilates');
    expect(aulas.single.rotuloTipo, 'Em grupo');
    expect(aulas.single.vagasTotais, 8);
  });

  test('buscarAulas sem categoria não envia o parâmetro', () async {
    late http.Request enviado;
    await _repo(
      (_) => http.Response(jsonEncode({'itens': []}), 200),
      (r) => enviado = r,
    ).buscarAulas(data: DateTime(2026, 11, 29));

    expect(enviado.url.queryParameters.containsKey('categoria'), isFalse);
  });

  test(
    'buscarMeusAgendamentos envia o período e lê os campos da aula',
    () async {
      late http.Request enviado;
      final itens = await _repo(
        (_) => http.Response(
          jsonEncode({
            'itens': [
              {
                'id_agendamento': 10,
                'id_aluno': 7,
                'id_aula': 5,
                'data_agendamento': '2026-11-20',
                'status': 'agendado',
                'data_presenca': null,
                'data_cancelamento': null,
                'data_aula': '2026-12-02',
                'hora_inicio': '07:00',
                'hora_fim': '08:00',
                'tipo': 'individual',
                'categoria': 'funcional',
                'professor': 'Carla Dias',
                'vagas_maxima': 1,
              },
            ],
            'limit': 100,
            'offset': 0,
            'total': 1,
          }),
          200,
        ),
        (r) => enviado = r,
      ).buscarMeusAgendamentos(periodo: PeriodoAgendamento.futuro);

      expect(enviado.url.path, '/agendamentos');
      expect(enviado.url.queryParameters['periodo'], 'futuro');
      expect(itens.single.id, 10);
      expect(itens.single.rotuloTipo, 'Personal');
      expect(itens.single.professor, 'Carla Dias');
    },
  );

  test('agendarAula envia POST com id_aula', () async {
    late http.Request enviado;
    await _repo(
      (_) => http.Response(jsonEncode({'id_agendamento': 10}), 201),
      (r) => enviado = r,
    ).agendarAula(5);

    expect(enviado.method, 'POST');
    expect(enviado.url.path, '/agendamentos');
    expect(jsonDecode(enviado.body), {'id_aula': 5});
  });

  test('agendarAula propaga o código de erro do servidor', () async {
    final repo = _repo(
      (_) => http.Response(
        jsonEncode({'codigo': 'AGENDAMENTO_DUPLICADO', 'mensagem': 'x'}),
        409,
      ),
    );

    expect(
      () => repo.agendarAula(5),
      throwsA(
        isA<ApiException>().having(
          (e) => e.codigo,
          'codigo',
          'AGENDAMENTO_DUPLICADO',
        ),
      ),
    );
  });

  test('cancelarAgendamento envia PATCH com status cancelado', () async {
    late http.Request enviado;
    await _repo(
      (_) => http.Response(jsonEncode({'id_agendamento': 10}), 200),
      (r) => enviado = r,
    ).cancelarAgendamento(10);

    expect(enviado.method, 'PATCH');
    expect(enviado.url.path, '/agendamentos/10');
    expect(jsonDecode(enviado.body), {'status': 'cancelado'});
  });

  test('resposta sem itens vira RESPOSTA_INVALIDA', () async {
    final repo = _repo((_) => http.Response(jsonEncode({'x': 1}), 200));

    expect(
      () => repo.buscarAulas(data: DateTime(2026, 11, 29)),
      throwsA(
        isA<ApiException>().having(
          (e) => e.codigo,
          'codigo',
          'RESPOSTA_INVALIDA',
        ),
      ),
    );
  });
}
