import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../inicio/data/admin_repository.dart';

/// Treino de um aluno, na visão do professor.
class TreinoDoAluno {
  final String id;
  final String nome;
  final bool concluidoHoje;

  const TreinoDoAluno({
    required this.id,
    required this.nome,
    required this.concluidoHoje,
  });
}

class ExecucaoTreino {
  final String treino;
  final String? idTreino;

  /// `AAAA-MM-DD`.
  final String data;
  final bool concluido;

  const ExecucaoTreino({
    required this.treino,
    this.idTreino,
    required this.data,
    required this.concluido,
  });

  factory ExecucaoTreino.fromJson(Map<String, dynamic> json) => ExecucaoTreino(
    treino: json['treino_nome'] as String,
    idTreino: (json['id_treino'] as int?)?.toString(),
    data: json['data_execucao'] as String,
    concluido: json['status'] as bool,
  );
}

/// Histórico dos últimos 30 dias. O total vem do backend.
class HistoricoAluno {
  final int total;
  final List<ExecucaoTreino> execucoes;

  const HistoricoAluno({required this.total, required this.execucoes});
}

abstract class TreinosProfessorRepository {
  Future<void> criarTreinoPersonalizado({
    required String nome,
    required String tipo,
    required int idAluno,
    required List<ExercicioDoTreinoLivre> exercicios,
  });

  Future<List<TreinoDoAluno>> listarDoAluno(int idAluno);
  Future<HistoricoAluno> historico(int idAluno);
}

class TreinosProfessorRepositoryHttp implements TreinosProfessorRepository {
  final ApiClient _api;

  const TreinosProfessorRepositoryHttp(this._api);

  @override
  Future<void> criarTreinoPersonalizado({
    required String nome,
    required String tipo,
    required int idAluno,
    required List<ExercicioDoTreinoLivre> exercicios,
  }) async {
    await _api.post('/treinos', {
      'nome': nome,
      'tipo': tipo,
      'id_aluno': idAluno,
      'exercicios': exercicios.map(exercicioDoTreinoJson).toList(),
    });
  }

  @override
  Future<List<TreinoDoAluno>> listarDoAluno(int idAluno) async {
    final historicoDoAluno = await historico(idAluno);
    final hoje = DateTime.now().toIso8601String().substring(0, 10);
    final feitosHoje = {
      for (final execucao in historicoDoAluno.execucoes)
        if (execucao.concluido && execucao.data == hoje) execucao.idTreino,
    };
    final treinos = <TreinoDoAluno>[];
    try {
      while (true) {
        final pagina = await _api.get(
          '/treinos',
          query: {
            'id_aluno': '$idAluno',
            'origem': 'personalizado',
            'limit': '100',
            'offset': '${treinos.length}',
          },
        );
        final itens = (pagina['itens'] as List).cast<Map<String, dynamic>>();
        for (final treino in itens) {
          final id = (treino['id_treino'] as int).toString();
          treinos.add(
            TreinoDoAluno(
              id: id,
              nome: treino['nome'] as String,
              concluidoHoje: feitosHoje.contains(id),
            ),
          );
        }
        if (itens.isEmpty || treinos.length >= (pagina['total'] as int)) {
          return treinos;
        }
      }
    } on TypeError {
      throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
    }
  }

  @override
  Future<HistoricoAluno> historico(int idAluno) =>
      consultarHistoricoTreinos(_api, idAluno: idAluno);
}

Future<HistoricoAluno> consultarHistoricoTreinos(
  ApiClient api, {
  int? idAluno,
}) async {
  final execucoes = <ExecucaoTreino>[];
  try {
    while (true) {
      final pagina = await api.get(
        '/treinos/historico',
        query: {
          if (idAluno != null) 'id_aluno': '$idAluno',
          'limit': '100',
          'offset': '${execucoes.length}',
        },
      );
      final itens = (pagina['itens'] as List).cast<Map<String, dynamic>>();
      execucoes.addAll(itens.map(ExecucaoTreino.fromJson));
      final total = pagina['total'] as int;
      if (itens.isEmpty || execucoes.length >= total) {
        return HistoricoAluno(total: total, execucoes: execucoes);
      }
    }
  } on TypeError {
    throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
  }
}
