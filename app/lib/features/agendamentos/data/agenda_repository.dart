import 'agendamento.dart';
import 'aula.dart';

/// Contrato de acesso aos dados de agenda do aluno: aulas do dia e
/// agendamentos. As telas só conhecem esta interface.
///
/// Os métodos devem lançar uma exceção quando a operação falhar; as telas
/// tratam isso mostrando mensagem de erro.
abstract class AgendaRepository {
  /// Aulas do dia [data], opcionalmente só de uma [categoria] (código).
  Future<List<Aula>> buscarAulas({required DateTime data, String? categoria});

  /// Confirma o agendamento do aluno na aula [idAula].
  /// Deve lançar uma exceção se não for possível agendar (ex.: aula lotada).
  Future<void> agendarAula(int idAula);

  /// Agendamentos do aluno no [periodo] (futuros ou passados).
  Future<List<Agendamento>> buscarMeusAgendamentos({
    required PeriodoAgendamento periodo,
  });

  /// Cancela o agendamento [idAgendamento].
  /// Deve lançar uma exceção se não for possível cancelar (ex.: fora do prazo).
  Future<void> cancelarAgendamento(int idAgendamento);
}
