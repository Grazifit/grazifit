String rotuloTipoTreino(String tipo) => switch (tipo) {
  'forca' => 'Força',
  'hipertrofia' => 'Hipertrofia',
  'resistencia' => 'Resistência',
  'cardio' => 'Cardio',
  'mobilidade' => 'Mobilidade',
  _ => tipo,
};

/// Treino exibido na lista do aluno.
class TreinoResumo {
  final String id;
  final String nome;
  final String objetivo;

  const TreinoResumo({
    required this.id,
    required this.nome,
    required this.objetivo,
  });

  factory TreinoResumo.fromJson(Map<String, dynamic> json) {
    return TreinoResumo(
      id: (json['id_treino'] as int).toString(),
      nome: json['nome'] as String,
      objetivo: rotuloTipoTreino(json['tipo'] as String),
    );
  }
}

class TreinosDoAluno {
  /// Nome exibido quando todos os personalizados são do mesmo professor.
  final String? professor;
  final List<TreinoResumo> treinosDoProfessor;
  final List<TreinoResumo> treinosLivres;

  const TreinosDoAluno({
    required this.professor,
    required this.treinosDoProfessor,
    required this.treinosLivres,
  });
}
