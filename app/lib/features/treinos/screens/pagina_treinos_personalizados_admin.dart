import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/repositorios.dart';
import '../../../core/network/api_exception.dart';
import '../../inicio/screens/paginas_admin.dart';
import '../state/treino_livre_detalhe_admin_state.dart';
import '../state/treinos_personalizados_admin_state.dart';
import 'pagina_montar_treino_livre_admin.dart';
import 'pagina_montar_treino_personalizado_admin.dart';
import 'selecao_pessoa_admin_screen.dart';
import 'treino_livre_detalhe_admin_screen.dart';
import 'treinos_personalizados_admin_screen.dart';

final treinosPersonalizadosAdminProvider =
    FutureProvider.autoDispose<List<TreinoPersonalizadoAdminItem>>(
  (ref) => Repositorios.admin.buscarTreinosPersonalizados(),
);

final treinoPersonalizadoDetalheAdminProvider = FutureProvider.autoDispose
    .family<TreinoLivreDetalheAdminData, int>(
  (ref, id) => Repositorios.admin.buscarTreino(id),
);

final alunosSelecaoAdminProvider =
    FutureProvider.autoDispose<List<PessoaAdminItem>>(
  (ref) => Repositorios.admin.buscarAlunosParaSelecao(),
);

final professoresSelecaoAdminProvider =
    FutureProvider.autoDispose<List<PessoaAdminItem>>(
  (ref) => Repositorios.admin.buscarProfessoresParaSelecao(),
);

bool _semRede(Object? e) => e is ApiException && e.semResposta && !e.pendente;

/// Lista de treinos personalizados (Admin), carregada por
/// `GET /treinos?origem=personalizado`. Tocar num treino abre o detalhe; o
/// botão "Novo treino" abre a montagem.
class PaginaTreinosPersonalizadosAdmin extends ConsumerWidget {
  const PaginaTreinosPersonalizadosAdmin({super.key, this.onNavegar});

  /// Troca de aba na casca quando o Admin sai pelo rodapé.
  final ValueChanged<int>? onNavegar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(treinosPersonalizadosAdminProvider);
    final estado = v.isLoading && !v.hasValue
        ? EstadoTreinosPersonalizadosAdmin.carregando
        : v.hasError
            ? (_semRede(v.error)
                ? EstadoTreinosPersonalizadosAdmin.semConexao
                : EstadoTreinosPersonalizadosAdmin.erro)
            : (v.value?.isEmpty ?? true)
                ? EstadoTreinosPersonalizadosAdmin.vazio
                : EstadoTreinosPersonalizadosAdmin.dados;

    return TreinosPersonalizadosAdminScreen(
      estado: estado,
      treinos: v.valueOrNull ?? const [],
      onAbrirTreino: (treino) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PaginaTreinoPersonalizadoDetalheAdmin(id: treino.id),
        ),
      ),
      // Livres: é a tela de baixo na pilha (ou a casca).
      onAbrirTreinosLivres: () => Navigator.of(context).maybePop(),
      onAbrirExercicios: () => Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PaginaBibliotecaExerciciosAdmin(onNavegar: onNavegar),
        ),
      ),
      onNovoTreino: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const PaginaMontarTreinoPersonalizadoAdmin(),
        ),
      ),
      onTentarNovamente: () => ref.invalidate(treinosPersonalizadosAdminProvider),
      onNavegar: (indice) =>
          navegarPeloRodape(context, indice, onNavegar: onNavegar),
    );
  }
}

/// Detalhe de um treino personalizado (Admin), carregado por
/// `GET /treinos/:id`: mostra o aluno e o professor. O botão "Editar treino"
/// abre a edição; se o treino for excluído lá, o detalhe também fecha.
class PaginaTreinoPersonalizadoDetalheAdmin extends ConsumerWidget {
  const PaginaTreinoPersonalizadoDetalheAdmin({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(treinoPersonalizadoDetalheAdminProvider(id));
    final estado = v.isLoading && !v.hasValue
        ? EstadoTreinoLivreDetalheAdmin.carregando
        : v.hasError
            ? (_semRede(v.error)
                ? EstadoTreinoLivreDetalheAdmin.semConexao
                : EstadoTreinoLivreDetalheAdmin.erro)
            : EstadoTreinoLivreDetalheAdmin.dados;

    final treino = v.valueOrNull;
    return TreinoLivreDetalheAdminScreen(
      estado: estado,
      treino: treino,
      onAbrirExercicio: (exercicio) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PaginaExercicioDetalheAdmin(id: exercicio.id),
        ),
      ),
      onTentarNovamente: () =>
          ref.invalidate(treinoPersonalizadoDetalheAdminProvider(id)),
      onEditar: treino == null
          ? null
          : () async {
              final navigator = Navigator.of(context);
              final resultado = await navigator.push<ResultadoEdicaoTreinoLivre>(
                MaterialPageRoute(
                  builder: (_) =>
                      PaginaEditarTreinoPersonalizadoAdmin(treino: treino),
                ),
              );
              if (resultado == ResultadoEdicaoTreinoLivre.excluido) {
                navigator.pop();
              }
            },
    );
  }
}

/// Lista de seleção de aluno ou professor. Fecha devolvendo o escolhido.
class PaginaSelecaoPessoaAdmin extends ConsumerWidget {
  const PaginaSelecaoPessoaAdmin({
    super.key,
    required this.aluno,
    this.selecionadoId,
  });

  /// `true` lista alunos; `false`, professores.
  final bool aluno;
  final int? selecionadoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider =
        aluno ? alunosSelecaoAdminProvider : professoresSelecaoAdminProvider;
    final v = ref.watch(provider);
    final estado = v.isLoading && !v.hasValue
        ? EstadoSelecaoPessoaAdmin.carregando
        : v.hasError
            ? (_semRede(v.error)
                ? EstadoSelecaoPessoaAdmin.semConexao
                : EstadoSelecaoPessoaAdmin.erro)
            : (v.value?.isEmpty ?? true)
                ? EstadoSelecaoPessoaAdmin.vazio
                : EstadoSelecaoPessoaAdmin.dados;

    return SelecaoPessoaAdminScreen(
      titulo: aluno ? 'Selecionar aluno' : 'Selecionar professor',
      hintBusca: aluno ? 'Buscar aluno' : 'Buscar professor',
      estado: estado,
      pessoas: v.valueOrNull ?? const [],
      selecionadoId: selecionadoId,
      onSelecionar: (pessoa) => Navigator.of(context).pop(pessoa),
      onTentarNovamente: () => ref.invalidate(provider),
    );
  }
}
