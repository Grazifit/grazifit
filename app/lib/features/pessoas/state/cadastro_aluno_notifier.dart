import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/dtos/aluno_criacao_dto.dart';

import '../../../core/network/api_exception.dart';
import '../data/aluno_repository.dart';

/// Estado do envio do cadastro de aluno. `data(null)` = ocioso;
/// `data(id)` = criado; `loading` e `error` (com [ApiException]).
class CadastroAlunoNotifier extends AutoDisposeNotifier<AsyncValue<int?>> {
  @override
  AsyncValue<int?> build() => const AsyncValue.data(null);

  Future<void> salvar(AlunoCriacaoDto aluno) async {
    if (state.isLoading) return;
    state = const AsyncValue.loading();
    try {
      final id = await ref.read(alunoRepositoryProvider).criar(aluno);
      state = AsyncValue.data(id);
    } on ApiException catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final cadastroAlunoProvider =
    NotifierProvider.autoDispose<CadastroAlunoNotifier, AsyncValue<int?>>(
      CadastroAlunoNotifier.new,
    );
