import 'package:shared/dtos/aula_rotulos.dart';

/// Estado da aula na agenda, derivado de `status` e das vagas.
enum StatusAula { disponivel, lotada, cancelada }

/// Aula do dia, como `GET /aulas` a devolve. Códigos (categoria, tipo) são
/// traduzidos para rótulos pelos getters.
class Aula {
  final int id;

  /// `AAAA-MM-DD`.
  final String data;
  final String horarioInicio; // ex.: "07:00"
  final String horarioFim; // ex.: "08:00"

  /// Código da categoria (ex.: `pilates`).
  final String categoria;

  /// Código do tipo (ex.: `coletiva`).
  final String tipo;
  final int vagasOcupadas;
  final int vagasTotais;

  /// `false` quando a aula foi cancelada.
  final bool ativa;

  /// Nome do professor da aula; `null` quando o backend não o devolve.
  final String? professor;

  const Aula({
    required this.id,
    required this.data,
    required this.horarioInicio,
    required this.horarioFim,
    required this.categoria,
    required this.tipo,
    required this.vagasOcupadas,
    required this.vagasTotais,
    this.ativa = true,
    this.professor,
  });

  String get rotuloCategoria => rotuloCategoriaAula(categoria);

  String get rotuloTipo => rotuloTipoAula(tipo);

  int get vagasRestantes => vagasTotais - vagasOcupadas;

  StatusAula get status {
    if (!ativa) return StatusAula.cancelada;
    if (vagasRestantes <= 0) return StatusAula.lotada;
    return StatusAula.disponivel;
  }

  factory Aula.fromJson(Map<String, dynamic> json) {
    return Aula(
      id: json['id_aula'] as int,
      data: json['data'] as String,
      horarioInicio: json['hora_inicio'] as String,
      horarioFim: json['hora_fim'] as String,
      categoria: json['categoria'] as String,
      tipo: json['tipo'] as String,
      vagasOcupadas: (json['vagas_ocupadas'] as num).toInt(),
      vagasTotais: (json['vagas_maxima'] as num).toInt(),
      ativa: json['status'] as bool,
      professor: json['professor'] as String?,
    );
  }
}
