import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/dtos/aluno_criacao_dto.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

final alunoRepositoryProvider = Provider<AlunoRepository>(
  (ref) => AlunoRepository(ref.watch(apiClientProvider)),
);

class AlunoRepository {
  const AlunoRepository(this._api);

  final ApiClient _api;

  /// `POST /aluno`. Devolve o `id_aluno` criado.
  Future<int> criar(AlunoCriacaoDto aluno) async {
    final json = await _api.post('/aluno', aluno.toJson());
    final id = json['id_aluno'];
    if (id is! int) throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
    return id;
  }
}
