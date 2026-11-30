import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/erros/codigo_erro.dart';

import '../../../core/data/repositorios.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../state/treino_livre_detalhe_admin_state.dart';
import '../state/treinos_personalizados_admin_state.dart';
import 'montar_treino_livre_admin_screen.dart';
import 'pagina_montar_treino_livre_admin.dart';
import 'pagina_treinos_personalizados_admin.dart';

Future<PessoaAdminItem?> _escolherPessoa(
  BuildContext context, {
  required bool aluno,
  PessoaAdminItem? atual,
}) {
  return Navigator.of(context).push<PessoaAdminItem>(
    MaterialPageRoute(
      builder: (_) =>
          PaginaSelecaoPessoaAdmin(aluno: aluno, selecionadoId: atual?.id),
    ),
  );
}

/// Liga "Montar treino personalizado" ao backend: o Admin escolhe o aluno e o
/// professor (qualquer um, sem exigir vínculo), os exercícios da biblioteca e
/// salva com `POST /treinos`.
class PaginaMontarTreinoPersonalizadoAdmin extends ConsumerWidget {
  const PaginaMontarTreinoPersonalizadoAdmin({super.key});

  Future<void> _salvar(
    BuildContext context,
    WidgetRef ref,
    TreinoLivreAdminDraft treino,
  ) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await Repositorios.admin.criarTreinoPersonalizado(
      nome: treino.nome,
      tipo: treino.tipo.codigo,
      idAluno: treino.idAluno!,
      idProfessor: treino.idProfessor!,
      exercicios: exerciciosParaRepositorio(treino.exercicios),
    );
    ref.invalidate(treinosPersonalizadosAdminProvider);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Treino salvo.')));
    navigator.pop(true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      MontarTreinoLivreAdminScreen(
        titulo: 'Montar treino personalizado',
        textoBotao: 'Salvar treino',
        mensagemSalvo: 'Treino salvo.',
        ajudaNome: 'Exclusivo do aluno e do professor escolhidos',
        personalizado: true,
        onEscolherAluno: (atual) =>
            _escolherPessoa(context, aluno: true, atual: atual),
        onEscolherProfessor: (atual) =>
            _escolherPessoa(context, aluno: false, atual: atual),
        onAdicionarExercicio: () => escolherExercicioParaTreino(context),
        onSalvarTreino: (treino) => _salvar(context, ref, treino),
      );
}

/// Edição de treino personalizado (Admin): `PATCH /treinos/:id` e `DELETE
/// /treinos/:id`. Além do que a edição de treino livre faz, o Admin troca o
/// aluno e o professor (sempre os dois, nunca vazios). Ao excluir (com
/// confirmação), fecha avisando o detalhe, que também fecha.
class PaginaEditarTreinoPersonalizadoAdmin extends ConsumerStatefulWidget {
  const PaginaEditarTreinoPersonalizadoAdmin({super.key, required this.treino});

  final TreinoLivreDetalheAdminData treino;

  @override
  ConsumerState<PaginaEditarTreinoPersonalizadoAdmin> createState() =>
      _PaginaEditarTreinoPersonalizadoAdminState();
}

class _PaginaEditarTreinoPersonalizadoAdminState
    extends ConsumerState<PaginaEditarTreinoPersonalizadoAdmin> {
  bool _excluindo = false;

  TreinoLivreDetalheAdminData get treino => widget.treino;

  void _atualizarListas() {
    ref.invalidate(treinosPersonalizadosAdminProvider);
    ref.invalidate(treinoPersonalizadoDetalheAdminProvider(treino.id));
  }

  void _avisar(String mensagem) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _salvar(TreinoLivreAdminDraft draft) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // Tipo fora das opções da tela (valor desconhecido): só vai se foi escolhido.
    final tipoConhecido = TipoTreinoLivreAdmin.values.any(
      (t) => t.codigo == treino.tipo,
    );
    try {
      await Repositorios.admin.atualizarTreinoPersonalizado(
        treino.id,
        nome: draft.nome,
        tipo: draft.tipoAlterado || tipoConhecido ? draft.tipo.codigo : null,
        idAluno: draft.idAluno!,
        idProfessor: draft.idProfessor!,
        exercicios: exerciciosParaRepositorio(draft.exercicios),
      );
    } on ApiException catch (erro) {
      if (!mounted) return;
      _avisar(mensagemDoErro(erro));
      return;
    }
    _atualizarListas();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Treino atualizado.')));
    navigator.pop(ResultadoEdicaoTreinoLivre.salvo);
  }

  Future<void> _excluir() async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir o treino?'),
        content: Text(
          'O treino "${treino.nome}" será apagado. '
          'Esta ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: corErro),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;

    setState(() => _excluindo = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await Repositorios.admin.excluirTreinoPersonalizado(treino.id);
    } on ApiException catch (erro) {
      if (!mounted) return;
      setState(() => _excluindo = false);
      _avisar(
        erro.codigoErro == CodigoErro.registroEmUso
            ? 'Este treino tem execuções registradas e não pode ser excluído.'
            : mensagemDoErro(erro),
      );
      return;
    }
    _atualizarListas();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Treino excluído.')));
    navigator.pop(ResultadoEdicaoTreinoLivre.excluido);
  }

  @override
  Widget build(BuildContext context) {
    final tipoInicial = TipoTreinoLivreAdmin.values
        .where((t) => t.codigo == treino.tipo)
        .firstOrNull;
    return MontarTreinoLivreAdminScreen(
      titulo: 'Editar treino',
      textoBotao: 'Salvar alterações',
      mensagemSalvo: 'Treino atualizado.',
      ajudaNome: 'Exclusivo do aluno e do professor escolhidos',
      nomeInicial: treino.nome,
      tipoInicial: tipoInicial,
      edicao: true,
      personalizado: true,
      alunoInicial: treino.idAluno == null
          ? null
          : PessoaAdminItem(id: treino.idAluno!, nome: treino.alunoNome ?? ''),
      professorInicial: treino.idProfessor == null
          ? null
          : PessoaAdminItem(
              id: treino.idProfessor!,
              nome: treino.professorNome ?? '',
            ),
      onEscolherAluno: (atual) =>
          _escolherPessoa(context, aluno: true, atual: atual),
      onEscolherProfessor: (atual) =>
          _escolherPessoa(context, aluno: false, atual: atual),
      exerciciosIniciais: [
        for (final e in treino.exercicios)
          ExercicioTreinoLivreAdmin(
            id: '${e.idExercicio}',
            nome: e.nome,
            tipo: e.tipo,
            series: e.series,
            repeticoes: e.repeticoes,
            carga: e.carga,
            duracaoMinutos: e.duracaoMinutos,
            duracaoSegundos: e.duracaoSegundos,
          ),
      ],
      onAdicionarExercicio: () => escolherExercicioParaTreino(context),
      onEditarExercicio: (e) => editarDadosDoExercicioNoTreino(context, e),
      onSalvarTreino: _salvar,
      onExcluirTreino: _excluir,
      excluindo: _excluindo,
    );
  }
}
