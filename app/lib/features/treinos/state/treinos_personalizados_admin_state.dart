/// Estados e dados de apresentação da lista de treinos personalizados (Admin).
/// A integração fornece os itens; a tela não mantém exemplos locais.
enum EstadoTreinosPersonalizadosAdmin {
  carregando,
  vazio,
  erro,
  semConexao,
  dados,
}

/// Estados da lista de seleção de aluno ou professor.
enum EstadoSelecaoPessoaAdmin { carregando, vazio, erro, semConexao, dados }

/// Treino personalizado: sempre ligado a um aluno e a um professor
/// (`ck_treino_origem`).
class TreinoPersonalizadoAdminItem {
  const TreinoPersonalizadoAdminItem({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.alunoNome,
    required this.professorNome,
  });

  final int id;
  final String nome;

  /// Tipo do domínio: forca, hipertrofia, resistencia, cardio ou mobilidade.
  final String tipo;
  final String alunoNome;
  final String professorNome;

  String get tipoExibicao => switch (tipo) {
        'forca' => 'Força',
        'hipertrofia' => 'Hipertrofia',
        'resistencia' => 'Resistência',
        'cardio' => 'Cardio',
        'mobilidade' => 'Mobilidade',
        _ => tipo,
      };

  /// Linha de apoio da lista: "Aluno · Professor".
  String get vinculados => '$alunoNome · $professorNome';
}

/// Aluno ou professor oferecido na seleção ao montar ou editar um treino.
class PessoaAdminItem {
  const PessoaAdminItem({required this.id, required this.nome});

  final int id;
  final String nome;
}
