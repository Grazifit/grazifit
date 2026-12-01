import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'treino_detalhe.dart';
import 'treino_resumo.dart';
import 'treinos_professor_repository.dart'
    show HistoricoAluno, consultarHistoricoTreinos;
import 'treinos_repository.dart';

/// Consultas de treino feitas com a sessão do aluno.
class TreinosRepositoryHttp implements TreinosRepository {
  const TreinosRepositoryHttp(this._api);

  final ApiClient _api;

  @override
  Future<TreinosDoAluno> buscarTreinos() async {
    final livres = <TreinoResumo>[];
    final personalizados = <TreinoResumo>[];
    final autores = <String?>{};
    var offset = 0;
    try {
      while (true) {
        final pagina = await _api.get(
          '/treinos',
          query: {'limit': '100', 'offset': '$offset'},
        );
        final itens = (pagina['itens'] as List).cast<Map<String, dynamic>>();
        final total = pagina['total'] as int;
        for (final item in itens) {
          final treino = TreinoResumo.fromJson(item);
          if (item['id_admin'] != null) {
            livres.add(treino);
          } else {
            personalizados.add(treino);
            autores.add(item['professor_nome'] as String?);
          }
        }
        offset += itens.length;
        if (itens.isEmpty || offset >= total) break;
      }
    } on TypeError {
      throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
    }
    return TreinosDoAluno(
      professor: autores.length == 1 ? autores.single : null,
      treinosDoProfessor: personalizados,
      treinosLivres: livres,
    );
  }

  @override
  Future<TreinoDetalhe> buscarTreino(String id) async {
    final json = await _api.get('/treinos/${Uri.encodeComponent(id)}');
    try {
      return TreinoDetalhe.fromJson(json);
    } on TypeError {
      throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
    }
  }

  @override
  Future<void> confirmarExecucao(String treinoId) async {
    await _api.post(
      '/treinos/${Uri.encodeComponent(treinoId)}/execucoes',
      const <String, dynamic>{},
    );
  }

  @override
  Future<HistoricoAluno> buscarHistorico() => consultarHistoricoTreinos(_api);
}
