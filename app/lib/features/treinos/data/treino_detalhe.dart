import 'treino_resumo.dart' show rotuloTipoTreino;

/// Exercício com a prescrição correspondente ao seu tipo.
class ExercicioTreino {
  final String id;
  final String nome;
  final String tipo;
  final int? series;
  final int? repeticoes;
  final int? duracaoMinutos;
  final int? duracaoSegundos;

  /// Texto da prescrição, por exemplo '20 kg' ou 'peso do corpo'.
  final String? carga;
  final String? observacao;
  final int? descansoSegundos;

  const ExercicioTreino({
    required this.id,
    required this.nome,
    required this.series,
    required this.repeticoes,
    this.tipo = 'musculacao',
    this.duracaoMinutos,
    this.duracaoSegundos,
    this.carga,
    this.observacao,
    this.descansoSegundos,
  });

  factory ExercicioTreino.fromJson(Map<String, dynamic> json) {
    return ExercicioTreino(
      id: (json['id_exercicio'] as int).toString(),
      nome: json['nome'] as String,
      tipo: json['tipo'] as String,
      series: json['series'] as int?,
      repeticoes: json['repeticoes'] as int?,
      carga: json['carga'] as String?,
      duracaoMinutos: json['duracao_minutos'] as int?,
      duracaoSegundos: json['duracao_segundos'] as int?,
    );
  }
}

class TreinoDetalhe {
  final String id;
  final String nome;
  final String objetivo;
  final String? professor;
  final List<ExercicioTreino> exercicios;

  const TreinoDetalhe({
    required this.id,
    required this.nome,
    required this.objetivo,
    required this.professor,
    required this.exercicios,
  });

  factory TreinoDetalhe.fromJson(Map<String, dynamic> json) {
    return TreinoDetalhe(
      id: (json['id_treino'] as int).toString(),
      nome: json['nome'] as String,
      objetivo: rotuloTipoTreino(json['tipo'] as String),
      professor: json['professor_nome'] as String?,
      exercicios: (json['exercicios'] as List<dynamic>)
          .map((e) => ExercicioTreino.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
