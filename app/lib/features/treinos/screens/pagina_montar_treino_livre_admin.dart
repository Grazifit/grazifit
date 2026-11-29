import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/repositorios.dart';
import '../../../core/design_system/components/campo_texto.dart';
import '../../exercicios/state/biblioteca_exercicios_admin_state.dart';
import '../../inicio/screens/paginas_admin.dart';
import 'montar_treino_livre_admin_screen.dart';

/// Liga "Montar treino livre" ao backend.
///
/// - Adicionar exercício: abre a biblioteca em modo de seleção e, escolhido o
///   exercício, pede séries, repetições e carga (a API exige os três).
/// - Salvar: `POST /treinos` (treino livre). Em caso de erro a tela mostra a
///   mensagem dela; ao salvar, atualiza a lista de treinos livres e fecha.
class PaginaMontarTreinoLivreAdmin extends ConsumerWidget {
  const PaginaMontarTreinoLivreAdmin({super.key});

  Future<ExercicioTreinoLivreAdmin?> _adicionar(BuildContext context) async {
    final escolhido = await Navigator.of(context).push<Object?>(
      MaterialPageRoute(
        builder: (_) =>
            const PaginaBibliotecaExerciciosAdmin(modoSelecao: true),
      ),
    );
    if (escolhido is! ExercicioBibliotecaAdminItem || !context.mounted) {
      return null;
    }
    return showDialog<ExercicioTreinoLivreAdmin>(
      context: context,
      builder: (_) => _DialogoSeriesRepeticoesCarga(exercicio: escolhido),
    );
  }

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
      exercicios: [
        for (final e in treino.exercicios)
          (
            idExercicio: int.parse(e.id),
            series: e.series,
            repeticoes: e.repeticoes,
            carga: e.carga,
          ),
      ],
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

/// Pede o que `treino_exercicio` exige: séries e repetições (inteiros
/// positivos) e carga (texto de 1 a 30 caracteres).
class _DialogoSeriesRepeticoesCarga extends StatefulWidget {
  const _DialogoSeriesRepeticoesCarga({required this.exercicio});

  final ExercicioBibliotecaAdminItem exercicio;

  @override
  State<_DialogoSeriesRepeticoesCarga> createState() =>
      _DialogoSeriesRepeticoesCargaState();
}

class _DialogoSeriesRepeticoesCargaState
    extends State<_DialogoSeriesRepeticoesCarga> {
  static const int _cargaMax = 30;
  static const int _int4Max = 2147483647;

  final _formKey = GlobalKey<FormState>();
  final _series = TextEditingController();
  final _repeticoes = TextEditingController();
  final _carga = TextEditingController();

  @override
  void dispose() {
    _series.dispose();
    _repeticoes.dispose();
    _carga.dispose();
    super.dispose();
  }

  String? _inteiroPositivo(String? valor) {
    final n = int.tryParse((valor ?? '').trim());
    if (n == null || n < 1 || n > _int4Max)
      return 'Informe um número maior que 0';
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
        id: '${widget.exercicio.id}',
        nome: widget.exercicio.nome,
        series: int.parse(_series.text.trim()),
        repeticoes: int.parse(_repeticoes.text.trim()),
        carga: _carga.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.exercicio.nome),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CampoTexto(
                label: 'Séries',
                controller: _series,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: _inteiroPositivo,
              ),
              const SizedBox(height: 12),
              CampoTexto(
                label: 'Repetições',
                controller: _repeticoes,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: _inteiroPositivo,
              ),
              const SizedBox(height: 12),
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
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(onPressed: _confirmar, child: const Text('Adicionar')),
      ],
    );
  }
}
