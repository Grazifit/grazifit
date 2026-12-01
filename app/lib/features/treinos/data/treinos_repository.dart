import 'treino_detalhe.dart';
import 'treino_resumo.dart';
import 'treinos_professor_repository.dart' show HistoricoAluno;

/// Contrato de acesso aos dados de treinos. As telas só conhecem esta
/// interface. A implementação usada é definida em `core/data/repositorios.dart`.
abstract class TreinosRepository {
  /// Lista de treinos do aluno: os montados pelo professor e os livres.
  Future<TreinosDoAluno> buscarTreinos();

  /// Busca o treino com seus exercícios.
  Future<TreinoDetalhe> buscarTreino(String id);

  /// Registra que o aluno executou o treino (hoje). Confirmar de novo no mesmo
  /// dia registra outra execução.
  Future<void> confirmarExecucao(String treinoId);

  /// Execuções do próprio aluno nos últimos 30 dias, da mais recente para a
  /// mais antiga. `total` é o da janela inteira.
  Future<HistoricoAluno> buscarHistorico();
}
