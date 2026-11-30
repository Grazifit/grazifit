import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/repositorios.dart';
import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/botao_primario.dart';
import '../../../core/design_system/components/campo_texto.dart';
import 'package:shared/erros/codigo_erro.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../../exercicios/state/biblioteca_exercicios_admin_state.dart';
import '../../inicio/data/admin_repository.dart';
import '../../inicio/screens/paginas_admin.dart';
import '../state/treino_livre_detalhe_admin_state.dart';
import 'montar_treino_livre_admin_screen.dart';

/// Liga "Montar treino livre" ao backend.
///
/// - Adicionar exercício: abre a biblioteca em modo de seleção e, escolhido o
///   exercício, abre a tela que pede séries, repetições e carga (a API exige os três).
/// - Salvar: `POST /treinos` (treino livre). Em caso de erro a tela mostra a
///   mensagem dela; ao salvar, atualiza a lista de treinos livres e fecha.
class PaginaMontarTreinoLivreAdmin extends ConsumerWidget {
  const PaginaMontarTreinoLivreAdmin({super.key});

  Future<ExercicioTreinoLivreAdmin?> _adicionar(BuildContext context) =>
      escolherExercicioParaTreino(context);

  Future<void> _salvar(
    BuildContext context,
    WidgetRef ref,
    TreinoLivreAdminDraft treino,
  ) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await Repositorios.admin.criarTreinoLivre(
      nome: treino.nome,
      tipo: treino.tipo.codigo,
      exercicios: exerciciosParaRepositorio(treino.exercicios),
    );
    ref.invalidate(treinosLivresAdminProvider);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Treino livre salvo.')));
    navigator.pop(true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      MontarTreinoLivreAdminScreen(
        onAdicionarExercicio: () => _adicionar(context),
        onSalvarTreino: (treino) => _salvar(context, ref, treino),
      );
}

/// Abre a biblioteca em modo de seleção e, escolhido o exercício, a tela que
/// pede séries, repetições e carga. Nulo se o Admin desistiu em qualquer passo.
Future<ExercicioTreinoLivreAdmin?> escolherExercicioParaTreino(
  BuildContext context,
) async {
  final escolhido = await Navigator.of(context).push<Object?>(
    MaterialPageRoute(
      builder: (_) => const PaginaBibliotecaExerciciosAdmin(modoSelecao: true),
    ),
  );
  if (escolhido is! ExercicioBibliotecaAdminItem || !context.mounted) {
    return null;
  }
  return Navigator.of(context).push<ExercicioTreinoLivreAdmin>(
    MaterialPageRoute(
      builder: (_) => _DadosDoExercicioNoTreino(
        id: escolhido.id,
        nome: escolhido.nome,
      ),
    ),
  );
}

/// Edita séries, repetições e carga de um exercício que já está no treino.
Future<ExercicioTreinoLivreAdmin?> editarDadosDoExercicioNoTreino(
  BuildContext context,
  ExercicioTreinoLivreAdmin exercicio,
) {
  return Navigator.of(context).push<ExercicioTreinoLivreAdmin>(
    MaterialPageRoute(
      builder: (_) => _DadosDoExercicioNoTreino(
        id: int.parse(exercicio.id),
        nome: exercicio.nome,
        inicial: exercicio,
      ),
    ),
  );
}

/// Resultado da página de edição, para o detalhe saber se deve fechar.
enum ResultadoEdicaoTreinoLivre { salvo, excluido }

List<ExercicioDoTreinoLivre> exerciciosParaRepositorio(
  List<ExercicioTreinoLivreAdmin> exercicios,
) => [
  for (final e in exercicios)
    (
      idExercicio: int.parse(e.id),
      series: e.series,
      repeticoes: e.repeticoes,
      carga: e.carga,
    ),
];

/// Edição de treino livre (Admin): `PATCH /treinos/:id` e `DELETE
/// /treinos/:id`. Mostra o erro pelo `codigo`; ao salvar, atualiza a lista e o
/// detalhe e volta. Ao excluir (com confirmação), fecha avisando o detalhe,
/// que também fecha.
class PaginaEditarTreinoLivreAdmin extends ConsumerStatefulWidget {
  const PaginaEditarTreinoLivreAdmin({super.key, required this.treino});

  final TreinoLivreDetalheAdminData treino;

  @override
  ConsumerState<PaginaEditarTreinoLivreAdmin> createState() =>
      _PaginaEditarTreinoLivreAdminState();
}

class _PaginaEditarTreinoLivreAdminState
    extends ConsumerState<PaginaEditarTreinoLivreAdmin> {
  bool _excluindo = false;

  TreinoLivreDetalheAdminData get treino => widget.treino;

  void _atualizarListas() {
    ref.invalidate(treinosLivresAdminProvider);
    ref.invalidate(treinoLivreDetalheAdminProvider(treino.id));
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
      await Repositorios.admin.atualizarTreinoLivre(
        treino.id,
        nome: draft.nome,
        tipo: draft.tipoAlterado || tipoConhecido ? draft.tipo.codigo : null,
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
      await Repositorios.admin.excluirTreinoLivre(treino.id);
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
      nomeInicial: treino.nome,
      tipoInicial: tipoInicial,
      edicao: true,
      exerciciosIniciais: [
        for (final e in treino.exercicios)
          ExercicioTreinoLivreAdmin(
            id: '${e.idExercicio}',
            nome: e.nome,
            series: e.series,
            repeticoes: e.repeticoes,
            carga: e.carga,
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

/// Tela que pede o que `treino_exercicio` exige: séries e repetições
/// (inteiros positivos) e carga (texto de 1 a 30 caracteres). Mesmo layout
/// dos formulários do Admin (ex.: "Novo exercício"). Voltar cancela.
class _DadosDoExercicioNoTreino extends StatefulWidget {
  const _DadosDoExercicioNoTreino({
    required this.id,
    required this.nome,
    this.inicial,
  });

  final int id;
  final String nome;

  /// Dados atuais, ao editar um exercício que já está no treino.
  final ExercicioTreinoLivreAdmin? inicial;

  @override
  State<_DadosDoExercicioNoTreino> createState() =>
      _DadosDoExercicioNoTreinoState();
}

class _DadosDoExercicioNoTreinoState extends State<_DadosDoExercicioNoTreino> {
  static const int _cargaMax = 30;
  static const int _int4Max = 2147483647;

  final _formKey = GlobalKey<FormState>();
  late final _series = TextEditingController(
    text: widget.inicial == null ? null : '${widget.inicial!.series}',
  );
  late final _repeticoes = TextEditingController(
    text: widget.inicial == null ? null : '${widget.inicial!.repeticoes}',
  );
  late final _carga = TextEditingController(text: widget.inicial?.carga);

  @override
  void dispose() {
    _series.dispose();
    _repeticoes.dispose();
    _carga.dispose();
    super.dispose();
  }

  String? _inteiroPositivo(String? valor) {
    final n = int.tryParse((valor ?? '').trim());
    if (n == null || n < 1 || n > _int4Max) {
      return 'Informe um número maior que 0';
    }
    return null;
  }

  String? _validarCarga(String? valor) {
    final texto = (valor ?? '').trim();
    if (texto.isEmpty) return 'Informe a carga';
    if (texto.length > _cargaMax) return 'Use até $_cargaMax caracteres';
    return null;
  }

  void _confirmar() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      ExercicioTreinoLivreAdmin(
        id: '${widget.id}',
        nome: widget.nome,
        series: int.parse(_series.text.trim()),
        repeticoes: int.parse(_repeticoes.text.trim()),
        carga: _carga.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Scaffold(
          appBar: appBarInterna(
            context,
            widget.inicial == null ? 'Adicionar exercício' : 'Editar exercício',
          ),
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Text(
                    widget.nome,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF26312F),
                    ),
                  ),
                  const SizedBox(height: 20),
                  CampoTexto(
                    label: 'Séries',
                    controller: _series,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: _inteiroPositivo,
                  ),
                  const SizedBox(height: 20),
                  CampoTexto(
                    label: 'Repetições',
                    controller: _repeticoes,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: _inteiroPositivo,
                  ),
                  const SizedBox(height: 20),
                  CampoTexto(
                    label: 'Carga',
                    controller: _carga,
                    hint: 'Ex.: 20 kg',
                    validator: _validarCarga,
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: BarraAcaoInferior(
            texto: widget.inicial == null
                ? 'Adicionar ao treino'
                : 'Salvar alterações',
            onPressed: _confirmar,
          ),
        ),
      ),
    );
  }
}
