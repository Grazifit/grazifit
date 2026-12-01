import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/repositorios.dart';
import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/botao_primario.dart';
import '../../../core/design_system/components/campo_texto.dart';
import '../../../core/design_system/components/texto_apoio.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../../vinculos/state/vinculos_providers.dart';
import '../state/treinos_providers.dart';
import 'montar_treino_livre_admin_screen.dart';
import 'pagina_montar_treino_livre_admin.dart';
import 'pagina_treinos_personalizados_admin.dart';

class MontarTreinoScreen extends ConsumerStatefulWidget {
  const MontarTreinoScreen({super.key, required this.idAluno});

  final int idAluno;

  @override
  ConsumerState<MontarTreinoScreen> createState() => _MontarTreinoScreenState();
}

class _MontarTreinoScreenState extends ConsumerState<MontarTreinoScreen> {
  static const _tipos = [
    TipoTreinoLivreAdmin.forca,
    TipoTreinoLivreAdmin.hipertrofia,
    TipoTreinoLivreAdmin.cardio,
  ];

  final _nomeController = TextEditingController();
  int _tipo = 0;

  final _exercicios = <({Object chave, ExercicioTreinoLivreAdmin exercicio})>[];
  bool _adicionando = false;
  bool _salvando = false;

  @override
  void dispose() {
    _nomeController.dispose();
    super.dispose();
  }

  void _reordenar(int antigo, int novo) {
    setState(() {
      final item = _exercicios.removeAt(antigo);
      _exercicios.insert(novo, item);
    });
  }

  Future<void> _adicionar() async {
    setState(() => _adicionando = true);
    try {
      final exercicio = await escolherExercicioParaTreino(
        context,
        somenteLeitura: true,
      );
      if (mounted && exercicio != null) {
        setState(
          () => _exercicios.add((chave: Object(), exercicio: exercicio)),
        );
      }
    } finally {
      if (mounted) setState(() => _adicionando = false);
    }
  }

  Future<void> _salvar() async {
    if (_salvando) return;
    final nome = _nomeController.text.trim();
    if (nome.isEmpty || nome.length > 120) {
      _avisar('Informe um nome de até 120 caracteres.');
      return;
    }

    setState(() => _salvando = true);
    try {
      await Repositorios.treinosProfessor.criarTreinoPersonalizado(
        nome: nome,
        tipo: _tipos[_tipo].codigo,
        idAluno: widget.idAluno,
        exercicios: exerciciosParaRepositorio([
          for (final item in _exercicios) item.exercicio,
        ]),
      );
      if (!mounted) return;
      ref.invalidate(treinosDoAlunoProvider(widget.idAluno));
      ref.invalidate(treinosPersonalizadosAdminProvider);
      _avisar('Treino salvo.');
      Navigator.of(context).pop(true);
    } on ApiException catch (erro) {
      if (mounted) _avisar(mensagemDoErro(erro));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  void _avisar(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    final tela = Scaffold(
      appBar: appBarInterna(context, 'Montar treino'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            CampoTexto(
              label: 'Nome do treino',
              controller: _nomeController,
              helper: 'Como o aluno verá',
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 20),
            const Text(
              'Aluno',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                ref
                        .watch(alunoDetalheProvider(widget.idAluno))
                        .valueOrNull
                        ?.nome ??
                    '—',
                style: const TextStyle(fontSize: 15, color: Colors.black87),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Tipo do treino',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < _tipos.length; i++)
                  _ChipTipo(
                    rotulo: _tipos[i].rotulo,
                    selecionado: i == _tipo,
                    onTap: () => setState(() => _tipo = i),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Exercícios',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              onReorderItem: _reordenar,
              children: [
                for (var i = 0; i < _exercicios.length; i++)
                  _LinhaExercicio(
                    key: ObjectKey(_exercicios[i].chave),
                    indice: i,
                    exercicio: _exercicios[i].exercicio,
                    ultima: i == _exercicios.length - 1,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: corInstitucional,
                  side: const BorderSide(color: corInstitucional),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: _adicionando ? null : _adicionar,
                child: const Text(
                  'Adicionar exercício',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BarraAcaoInferior(
        texto: 'Salvar treino',
        onPressed: _salvando ? null : _salvar,
      ),
    );
    return PopScope(
      canPop: !_salvando,
      child: AbsorbPointer(absorbing: _salvando, child: tela),
    );
  }
}

class _LinhaExercicio extends StatelessWidget {
  const _LinhaExercicio({
    super.key,
    required this.indice,
    required this.exercicio,
    required this.ultima,
  });

  final int indice;
  final ExercicioTreinoLivreAdmin exercicio;
  final bool ultima;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: ultima
            ? null
            : const Border(bottom: BorderSide(color: corDivisor)),
      ),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: indice,
            child: Icon(Icons.drag_handle, color: Colors.grey.shade600),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 16,
            child: Text(
              '${indice + 1}',
              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exercicio.nome,
                  style: const TextStyle(fontSize: 15, color: Colors.black87),
                ),
                const SizedBox(height: 2),
                TextoApoio(exercicio.resumo),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip com estado selecionado. O ChipFiltro do design system ainda não tem
/// esse estado; ideal é uma variante lá (aprovação do time).
class _ChipTipo extends StatelessWidget {
  const _ChipTipo({
    required this.rotulo,
    required this.selecionado,
    required this.onTap,
  });

  final String rotulo;
  final bool selecionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selecionado ? corInstitucional : corSuperficieSuave,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(
            rotulo,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: selecionado ? Colors.white : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }
}
