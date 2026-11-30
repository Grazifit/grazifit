import '../../exercicios/state/biblioteca_exercicios_admin_state.dart';

/// Estados e dados de apresentação do detalhe de um treino livre (Admin).
enum EstadoTreinoLivreDetalheAdmin { carregando, erro, semConexao, dados }

/// Exercício dentro do treino, na ordem de execução.
class ExercicioDoTreinoAdminItem {
  const ExercicioDoTreinoAdminItem({
    required this.idExercicio,
    required this.nome,
    required this.dificuldade,
    required this.ordem,
    required this.series,
    required this.repeticoes,
    required this.carga,
  });

  final int idExercicio;
  final String nome;
  final String dificuldade;
  final int ordem;
  final int series;
  final int repeticoes;

  /// Texto como cadastrado (ex.: "20 kg"); o banco guarda `carga` como texto.
  final String carga;

  /// Reaproveita o item da biblioteca para abrir o detalhe do exercício.
  ExercicioBibliotecaAdminItem get comoItemDaBiblioteca =>
      ExercicioBibliotecaAdminItem(
        id: idExercicio,
        nome: nome,
        dificuldade: dificuldade,
      );
}

class TreinoLivreDetalheAdminData {
  const TreinoLivreDetalheAdminData({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.exercicios,
    this.idAluno,
    this.idProfessor,
    this.alunoNome,
    this.professorNome,
  });

  final int id;
  final String nome;

  /// Só o treino personalizado tem aluno e professor (`ck_treino_origem`).
  final int? idAluno;
  final int? idProfessor;
  final String? alunoNome;
  final String? professorNome;

  /// Tipo do domínio: forca, hipertrofia, resistencia, cardio ou mobilidade.
  final String tipo;
  final List<ExercicioDoTreinoAdminItem> exercicios;

  String get tipoExibicao => switch (tipo) {
        'forca' => 'Força',
        'hipertrofia' => 'Hipertrofia',
        'resistencia' => 'Resistência',
        'cardio' => 'Cardio',
        'mobilidade' => 'Mobilidade',
        _ => tipo,
      };
}
