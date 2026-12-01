import 'package:shared/dtos/aula_serializer.dart' show dataParaJson;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'agenda_repository.dart';
import 'agendamento.dart';
import 'aula.dart';

/// Implementação de [AgendaRepository] sobre a API.
///
/// Erros chegam como [ApiException] com o `codigo` do servidor (ex.:
/// AULA_SEM_VAGAS, AGENDAMENTO_DUPLICADO, AULA_INATIVA,
/// AGENDAMENTO_FORA_DA_JANELA).
class AgendaRepositoryHttp implements AgendaRepository {
  const AgendaRepositoryHttp(this._api);

  final ApiClient _api;

  /// Máximo aceito pelo backend, para a lista do dia vir inteira.
  static const _limite = '100';

  @override
  Future<List<Aula>> buscarAulas({
    required DateTime data,
    String? categoria,
  }) async {
    final dia = dataParaJson(data);
    await _api.post('/aulas/gerar-recorrencias', {'data': dia});
    final json = await _api.get(
      '/aulas',
      query: {
        'data': dia,
        'limit': _limite,
        'categoria': ?categoria,
      },
    );
    return _itens(json, Aula.fromJson);
  }

  @override
  Future<void> agendarAula(int idAula) async {
    await _api.post('/agendamentos', {'id_aula': idAula});
  }

  @override
  Future<List<Agendamento>> buscarMeusAgendamentos({
    required PeriodoAgendamento periodo,
  }) async {
    final json = await _api.get(
      '/agendamentos',
      query: {'periodo': periodo.name, 'limit': _limite},
    );
    return _itens(json, Agendamento.fromJson);
  }

  @override
  Future<void> cancelarAgendamento(int idAgendamento) async {
    await _api.patch('/agendamentos/$idAgendamento', {'status': 'cancelado'});
  }

  List<T> _itens<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final itens = json['itens'];
    if (itens is! List) {
      throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
    }
    try {
      return itens.cast<Map<String, dynamic>>().map(fromJson).toList();
    } on TypeError {
      throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
    }
  }
}
