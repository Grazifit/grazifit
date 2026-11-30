/// Estados e dados de apresentação do detalhe de um exercício (Admin).
enum EstadoExercicioDetalheAdmin { carregando, erro, semConexao, dados }

class ExercicioDetalheAdminItem {
  const ExercicioDetalheAdminItem({
    required this.id,
    required this.nome,
    required this.instrucoes,
    required this.dificuldade,
    this.tipo = 'musculacao',
    this.descricao,
  });

  /// Valor de domínio: musculacao, cardio ou mobilidade.
  final String tipo;

  final int id;
  final String nome;
  final String instrucoes;
  final String? descricao;

  /// Valor de domínio: iniciante, intermediario ou avancado.
  final String dificuldade;

  String get dificuldadeExibicao => switch (dificuldade) {
        'iniciante' => 'Iniciante',
        'intermediario' => 'Intermediário',
        'avancado' => 'Avançado',
        _ => dificuldade,
      };
}
