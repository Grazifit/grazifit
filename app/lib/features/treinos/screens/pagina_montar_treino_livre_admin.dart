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
import '../../exercicios/state/tipo_exercicio.dart';
import '../../inicio/data/admin_repository.dart';
import '../../inicio/screens/paginas_admin.dart';
import '../state/treino_livre_detalhe_admin_state.dart';
import 'montar_treino_livre_admin_screen.dart';

/// Liga "Montar treino livre" ao backend.
///
/// - Adicionar exercício: abre a biblioteca em modo de seleção e, escolhido o
///   exercício, abre a tela que pede a prescrição na forma do tipo dele
///   (musculação: séries, repetições e carga; cardio: minutos; mobilidade:
///   séries e segundos).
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
/// pede a prescrição do tipo do exercício. Nulo se o Admin desistiu em qualquer
/// passo.
Future<ExercicioTreinoLivreAdmin?> escolherExercicioParaTreino(
  BuildContext context, {
  bool somenteLeitura = false,
}) async {
  final escolhido = await Navigator.of(context).push<Object?>(
    MaterialPageRoute(
      builder: (_) => PaginaBibliotecaExerciciosAdmin(
        modoSelecao: true,
        somenteLeitura: somenteLeitura,
        mostrarNavegacaoInferior: !somenteLeitura,
      ),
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
        tipo: escolhido.tipo,
      ),
    ),
  );
}

/// Edita a prescrição de um exercício que já está no treino.
Future<ExercicioTreinoLivreAdmin?> editarDadosDoExercicioNoTreino(
  BuildContext context,
  ExercicioTreinoLivreAdmin exercicio,
) {
  return Navigator.of(context).push<ExercicioTreinoLivreAdmin>(
    MaterialPageRoute(
      builder: (_) => _DadosDoExercicioNoTreino(
        id: int.parse(exercicio.id),
        nome: exercicio.nome,
        tipo: exercicio.tipo,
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
      duracaoMinutos: e.duracaoMinutos,
      duracaoSegundos: e.duracaoSegundos,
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

/// Tela que pede a prescrição do exercício no treino, na forma do tipo dele:
///
/// - musculação: séries e repetições (inteiros positivos) e carga (texto de 1 a
///   30 caracteres);
/// - cardio: duração em minutos;
/// - mobilidade: séries e duração em segundos.
///
/// Mesmo layout dos formulários do Admin (ex.: "Novo exercício"). Voltar
/// cancela.
class _DadosDoExercicioNoTreino extends StatefulWidget {
  const _DadosDoExercicioNoTreino({
    required this.id,
    required this.nome,
    required this.tipo,
    this.inicial,
  });

  final int id;
  final String nome;

  /// musculacao, cardio ou mobilidade.
  final String tipo;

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
  late final _series = TextEditingController(text: _texto(widget.inicial?.series));
  late final _repeticoes = TextEditingController(
    text: _texto(widget.inicial?.repeticoes),
  );
  late final _carga = TextEditingController(text: widget.inicial?.carga);
  late final _minutos = TextEditingController(
    text: _texto(widget.inicial?.duracaoMinutos),
  );
  late final _segundos = TextEditingController(
    text: _texto(widget.inicial?.duracaoSegundos),
  );

  bool get _cardio => widget.tipo == 'cardio';
  bool get _mobilidade => widget.tipo == 'mobilidade';

  static String? _texto(int? valor) => valor == null ? null : '$valor';

  @override
  void dispose() {
    _series.dispose();
    _repeticoes.dispose();
    _carga.dispose();
    _minutos.dispose();
    _segundos.dispose();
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

  int _inteiro(TextEditingController c) => int.parse(c.text.trim());

  void _confirmar() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    // Só os campos do tipo vão: o resto fica nulo (a API recusa o que não é
    // do tipo).
    Navigator.of(context).pop(
      ExercicioTreinoLivreAdmin(
        id: '${widget.id}',
        nome: widget.nome,
        tipo: widget.tipo,
        series: _cardio ? null : _inteiro(_series),
        repeticoes: _cardio || _mobilidade ? null : _inteiro(_repeticoes),
        carga: _cardio || _mobilidade ? null : _carga.text.trim(),
        duracaoMinutos: _cardio ? _inteiro(_minutos) : null,
        duracaoSegundos: _mobilidade ? _inteiro(_segundos) : null,
      ),
    );
  }

  Widget _campoInteiro(String label, TextEditingController controller) =>
      CampoTexto(
        label: label,
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        validator: _inteiroPositivo,
      );

  @override
  Widget build(BuildContext context) {
    final campos = <Widget>[
      if (_cardio)
        _campoInteiro('Duração (minutos)', _minutos)
      else ...[
        _campoInteiro('Séries', _series),
        const SizedBox(height: 20),
        if (_mobilidade)
          _campoInteiro('Duração (segundos)', _segundos)
        else ...[
          _campoInteiro('Repetições', _repeticoes),
          const SizedBox(height: 20),
          CampoTexto(
            label: 'Carga',
            controller: _carga,
            hint: 'Ex.: 20 kg',
            validator: _validarCarga,
          ),
        ],
      ],
    ];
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
                  const SizedBox(height: 4),
                  Text(
                    tipoDeExercicioExibicao(widget.tipo),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF78827F),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ...campos,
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
