import '../../exercicios/state/biblioteca_exercicios_admin_state.dart';
import '../../exercicios/state/tipo_exercicio.dart';

/// Estados e dados de apresentação do detalhe de um treino livre (Admin).
enum EstadoTreinoLivreDetalheAdmin { carregando, erro, semConexao, dados }

/// Exercício dentro do treino, na ordem de execução.
class ExercicioDoTreinoAdminItem {
  const ExercicioDoTreinoAdminItem({
    required this.idExercicio,
    required this.nome,
    required this.dificuldade,
    required this.ordem,
    this.tipo = 'musculacao',
    this.series,
    this.repeticoes,
    this.carga,
    this.duracaoMinutos,
    this.duracaoSegundos,
  });

  final int idExercicio;
  final String nome;
  final String dificuldade;
  final int ordem;

  /// Tipo do exercício: musculacao, cardio ou mobilidade. A prescrição tem a
  /// forma dele: musculação (séries, repetições e carga), cardio (minutos) ou
  /// mobilidade (séries e segundos). O que não é do tipo vem nulo.
  final String tipo;
  final int? series;
  final int? repeticoes;

  /// Texto como cadastrado (ex.: "20 kg"); o banco guarda `carga` como texto.
  final String? carga;
  final int? duracaoMinutos;
  final int? duracaoSegundos;

  /// Resumo para o detalhe do treino, na forma do tipo.
  String get resumo => resumoDaPrescricao(
        tipo: tipo,
        series: series,
        repeticoes: repeticoes,
        carga: carga,
        duracaoMinutos: duracaoMinutos,
        duracaoSegundos: duracaoSegundos,
        longo: true,
      );

  /// Reaproveita o item da biblioteca para abrir o detalhe do exercício.
  ExercicioBibliotecaAdminItem get comoItemDaBiblioteca =>
      ExercicioBibliotecaAdminItem(
        id: idExercicio,
        nome: nome,
        dificuldade: dificuldade,
        tipo: tipo,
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
