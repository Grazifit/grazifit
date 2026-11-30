import 'package:flutter/material.dart';

import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/botao_primario.dart';
import '../../../core/design_system/components/campo_texto.dart';
import '../../../core/design_system/components/linha_excluir.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../state/novo_exercicio_admin_form_state.dart';
import '../state/tipo_exercicio.dart';

/// Formulário de exercício da área Admin: cadastro e, com [exercicioInicial],
/// edição. O salvamento e a exclusão são fornecidos por callback.
///
/// Sem os parâmetros de edição, a tela é o cadastro de sempre. Com
/// [onExcluir], mostra a linha "Excluir exercício" no fim do formulário.
class NovoExercicioAdminScreen extends StatefulWidget {
  const NovoExercicioAdminScreen({
    super.key,
    this.dificuldadeInicial = 'intermediario',
    this.salvando = false,
    this.onSalvar,
    this.titulo = 'Novo exercício',
    this.textoBotao = 'Salvar exercício',
    this.exercicioInicial,
    this.onExcluir,
    this.excluindo = false,
  });

  final String dificuldadeInicial;
  final bool salvando;
  final ValueChanged<NovoExercicioAdminInput>? onSalvar;
  final String titulo;
  final String textoBotao;

  /// Valores que preenchem o formulário (modo edição).
  final NovoExercicioAdminInput? exercicioInicial;

  /// Quando informado, mostra a linha "Excluir exercício".
  final VoidCallback? onExcluir;
  final bool excluindo;

  @override
  State<NovoExercicioAdminScreen> createState() =>
      _NovoExercicioAdminScreenState();
}

class _NovoExercicioAdminScreenState extends State<NovoExercicioAdminScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nomeController = TextEditingController(
    text: widget.exercicioInicial?.nome,
  );
  late final _instrucoesController = TextEditingController(
    text: widget.exercicioInicial?.instrucoes,
  );
  late final _descricaoController = TextEditingController(
    text: widget.exercicioInicial?.descricao,
  );

  late String _dificuldade =
      widget.exercicioInicial?.dificuldade ?? widget.dificuldadeInicial;
  late String _tipo = widget.exercicioInicial?.tipo ?? 'musculacao';

  /// O tipo só se escolhe no cadastro; depois de criado, não muda.
  bool get _edicao => widget.exercicioInicial != null;

  static const _dificuldades = [
    ('iniciante', 'Iniciante'),
    ('intermediario', 'Intermediário'),
    ('avancado', 'Avançado'),
  ];

  @override
  void dispose() {
    _nomeController.dispose();
    _instrucoesController.dispose();
    _descricaoController.dispose();
    super.dispose();
  }

  void _salvar() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final callback = widget.onSalvar;
    if (callback == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('O cadastro aguarda a integração dos dados.'),
          ),
        );
      return;
    }

    callback(
      NovoExercicioAdminInput(
        nome: _nomeController.text.trim(),
        instrucoes: _instrucoesController.text.trim(),
        descricao: _descricaoController.text.trim().isEmpty
            ? null
            : _descricaoController.text.trim(),
        dificuldade: _dificuldade,
        tipo: _tipo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Scaffold(
            appBar: appBarInterna(context, widget.titulo),
            body: SafeArea(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    CampoTexto(
                      label: 'Nome',
                      controller: _nomeController,
                      helper: 'Único no sistema',
                      textCapitalization: TextCapitalization.sentences,
                      validator: _validarObrigatorio,
                    ),
                    const SizedBox(height: 20),
                    CampoTexto(
                      label: 'Instruções',
                      controller: _instrucoesController,
                      helper: 'Obrigatório — nenhum exercício existe sem instruções',
                      textCapitalization: TextCapitalization.sentences,
                      maxLines: 2,
                      minLines: 1,
                      validator: _validarObrigatorio,
                    ),
                    const SizedBox(height: 20),
                    CampoTexto(
                      label: 'Descrição',
                      controller: _descricaoController,
                      helper: 'Opcional',
                      textCapitalization: TextCapitalization.sentences,
                      maxLines: 2,
                      minLines: 1,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Tipo do exercício',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64706D),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_edicao) ...[
                      Text(
                        tipoDeExercicioExibicao(_tipo),
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF26312F),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'O tipo não pode ser alterado depois de criado.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF78827F),
                        ),
                      ),
                    ] else ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final tipo in tiposDeExercicio)
                            _OpcaoDificuldade(
                              rotulo: tipo.$2,
                              selecionada: _tipo == tipo.$1,
                              onSelecionar: () =>
                                  setState(() => _tipo = tipo.$1),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Define o que se informa ao pôr o exercício num treino.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF78827F),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    const Text(
                      'Dificuldade',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64706D),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final dificuldade in _dificuldades)
                          _OpcaoDificuldade(
                            rotulo: dificuldade.$2,
                            selecionada: _dificuldade == dificuldade.$1,
                            onSelecionar: () => setState(
                              () => _dificuldade = dificuldade.$1,
                            ),
                          ),
                      ],
                    ),
                    if (widget.onExcluir != null) ...[
                      const SizedBox(height: 24),
                      LinhaExcluir(
                        rotulo: 'Excluir exercício',
                        carregando: widget.excluindo,
                        onPressed: widget.salvando || widget.excluindo
                            ? null
                            : widget.onExcluir,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            bottomNavigationBar: BarraAcaoInferior(
              texto: widget.textoBotao,
              onPressed: widget.salvando || widget.excluindo ? null : _salvar,
            ),
          ),
        ),
      );
  }

  String? _validarObrigatorio(String? valor) {
    if (valor == null || valor.trim().isEmpty) return 'Campo obrigatório';
    return null;
  }
}

class _OpcaoDificuldade extends StatelessWidget {
  const _OpcaoDificuldade({
    required this.rotulo,
    required this.selecionada,
    required this.onSelecionar,
  });

  final String rotulo;
  final bool selecionada;
  final VoidCallback onSelecionar;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selecionada,
      label: rotulo,
      child: Material(
        color: selecionada ? corInstitucional : corSuperficieSuave,
        borderRadius: BorderRadius.circular(5),
        child: InkWell(
          onTap: onSelecionar,
          borderRadius: BorderRadius.circular(5),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Text(
              rotulo,
              style: TextStyle(
                color: selecionada ? Colors.white : const Color(0xFF33413F),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
