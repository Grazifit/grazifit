import 'package:shared/dtos/aula_rotulos.dart';

/// Período de `GET /agendamentos?periodo=`. Sem período, o backend devolve todos.
enum PeriodoAgendamento { futuro, passado }

/// Antecedência mínima para cancelar, igual à regra do backend.
const Duration antecedenciaCancelamento = Duration(hours: 2);

/// Agendamento do aluno em uma aula, como `GET /agendamentos` o devolve.
class Agendamento {
  final int id;
  final int idAula;

  /// `agendado`, `cancelado`, `presente` ou `faltou`.
  final String status;

  /// `AAAA-MM-DD`.
  final String dataAula;
  final String horarioInicio; // ex.: "07:00"
  final String horarioFim; // ex.: "08:00"
  final String categoria; // código, ex.: `musculacao`
  final String tipo; // código, ex.: `coletiva`
  final String professor;
  final int vagasMaxima;

  const Agendamento({
    required this.id,
    required this.idAula,
    required this.status,
    required this.dataAula,
    required this.horarioInicio,
    required this.horarioFim,
    required this.categoria,
    required this.tipo,
    required this.professor,
    required this.vagasMaxima,
  });

  /// Ex.: "07:00 - 08:00".
  String get horario => '$horarioInicio - $horarioFim';

  String get rotuloCategoria => rotuloCategoriaAula(categoria);

  String get rotuloTipo => rotuloTipoAula(tipo);

  bool get cancelado => status == 'cancelado';

  /// Início da aula no relógio local do aparelho.
  DateTime get inicio => DateTime.parse('${dataAula}T$horarioInicio:00');

  /// Só agendamento ativo com pelo menos [antecedenciaCancelamento] até a aula.
  bool podeCancelar(DateTime agora) =>
      !cancelado && inicio.difference(agora) >= antecedenciaCancelamento;

  String get rotuloStatus => switch (status) {
        'cancelado' => 'Cancelado',
        'presente' => 'Presente',
        'faltou' => 'Faltou',
        _ => 'Agendado',
      };

  factory Agendamento.fromJson(Map<String, dynamic> json) {
    return Agendamento(
      id: json['id_agendamento'] as int,
      idAula: json['id_aula'] as int,
      status: json['status'] as String,
      dataAula: json['data_aula'] as String,
      horarioInicio: json['hora_inicio'] as String,
      horarioFim: json['hora_fim'] as String,
      categoria: json['categoria'] as String,
      tipo: json['tipo'] as String,
      professor: json['professor'] as String,
      vagasMaxima: (json['vagas_maxima'] as num).toInt(),
    );
  }
}
