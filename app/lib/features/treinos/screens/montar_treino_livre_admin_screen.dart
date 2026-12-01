import 'package:flutter/material.dart';

import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/botao_primario.dart';
import '../../../core/design_system/components/campo_selecao.dart';
import '../../../core/design_system/components/campo_texto.dart';
import '../../../core/design_system/components/escala_toque.dart';
import '../../../core/design_system/components/linha_excluir.dart';
import '../../../core/design_system/components/texto_apoio.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../../../core/network/api_exception.dart';
import '../../exercicios/state/tipo_exercicio.dart';
import '../state/treinos_personalizados_admin_state.dart';

/// Tipos do domínio, na ordem dos filtros das listas.
enum TipoTreinoLivreAdmin {
  forca('forca', 'Força'),
  hipertrofia('hipertrofia', 'Hipertrofia'),
  resistencia('resistencia', 'Resistência'),
  cardio('cardio', 'Cardio'),
  mobilidade('mobilidade', 'Mobilidade');

  const TipoTreinoLivreAdmin(this.codigo, this.rotulo);

  final String codigo;
  final String rotulo;
}

/// Exercício já selecionado do catálogo. O Admin não cria dados de exercício
/// nesta tela; a escolha será fornecida pela integração com a biblioteca.
///
/// A prescrição tem a forma do [tipo] do exercício: musculação usa [series],
/// [repeticoes] e [carga]; cardio, [duracaoMinutos]; mobilidade, [series] e
/// [duracaoSegundos].
class ExercicioTreinoLivreAdmin {
  const ExercicioTreinoLivreAdmin({
    required this.id,
    required this.nome,
    this.tipo = 'musculacao',
    this.series,
    this.repeticoes,
    this.carga,
    this.duracaoMinutos,
    this.duracaoSegundos,
  });

  final String id;
  final String nome;

  /// musculacao, cardio ou mobilidade.
  final String tipo;
  final int? series;
  final int? repeticoes;
  final String? carga;
  final int? duracaoMinutos;
  final int? duracaoSegundos;

  String get resumo => resumoDaPrescricao(
        tipo: tipo,
        series: series,
        repeticoes: repeticoes,
        carga: carga,
        duracaoMinutos: duracaoMinutos,
        duracaoSegundos: duracaoSegundos,
      );
}

/// Dados de apresentação prontos para o callback que será ligado ao backend.
class TreinoLivreAdminDraft {
  const TreinoLivreAdminDraft({
    required this.nome,
    required this.tipo,
    required this.exercicios,
    this.tipoAlterado = false,
    this.idAluno,
    this.idProfessor,
  });

  final String nome;
  final TipoTreinoLivreAdmin tipo;
  final List<ExercicioTreinoLivreAdmin> exercicios;

  /// `true` quando o Admin tocou em um tipo. Na edição de um treino cujo tipo
  /// não está entre as opções da tela (valor fora do domínio conhecido), o
  /// tipo só deve ser enviado se foi escolhido de fato.
  final bool tipoAlterado;

  /// Aluno e professor escolhidos (só no treino personalizado).
  final int? idAluno;
  final int? idProfessor;
}

/// Montagem de treino livre. Com [edicao], é a edição de um treino existente:
/// cada exercício ganha a lixeira (remover) e o toque para editar séries,
/// repetições e carga, e [onExcluirTreino] mostra a linha "Excluir treino".
/// Sem os parâmetros de edição, é a criação de sempre.
class MontarTreinoLivreAdminScreen extends StatefulWidget {
  const MontarTreinoLivreAdminScreen({
    super.key,
    this.exerciciosIniciais = const [],
    this.onAdicionarExercicio,
    this.onSalvarTreino,
    this.mensagemErroSalvar,
    this.titulo = 'Montar treino livre',
    this.textoBotao = 'Salvar treino livre',
    this.mensagemSalvo = 'Treino livre salvo.',
    this.nomeInicial,
    this.tipoInicial,
    this.edicao = false,
    this.onEditarExercicio,
    this.onExcluirTreino,
    this.excluindo = false,
    this.personalizado = false,
    this.selecionarProfessor = true,
    this.alunoInicial,
    this.professorInicial,
    this.onEscolherAluno,
    this.onEscolherProfessor,
    this.ajudaNome = 'Disponível para todos os alunos',
  });

  final List<ExercicioTreinoLivreAdmin> exerciciosIniciais;
  final Future<ExercicioTreinoLivreAdmin?> Function()? onAdicionarExercicio;
  final Future<void> Function(TreinoLivreAdminDraft treino)? onSalvarTreino;
  final String Function(ApiException erro)? mensagemErroSalvar;
  final String titulo;
  final String textoBotao;
  final String mensagemSalvo;
  final String? nomeInicial;

  /// Tipo que vem marcado. Nulo na edição = nenhuma opção marcada (o tipo
  /// do treino não está entre as da tela).
  final TipoTreinoLivreAdmin? tipoInicial;
  final bool edicao;

  /// Toque numa linha (edição): devolve o exercício com os dados novos, ou
  /// nulo se cancelou.
  final Future<ExercicioTreinoLivreAdmin?> Function(
    ExercicioTreinoLivreAdmin exercicio,
  )? onEditarExercicio;

  /// Quando informado, mostra a linha "Excluir treino". A confirmação e o
  /// tratamento de erro ficam por conta de quem passa o callback.
  final VoidCallback? onExcluirTreino;

  /// Exclusão em andamento (depois da confirmação): a linha mostra o
  /// indicador e salvar/excluir ficam desativados.
  final bool excluindo;

  /// Treino personalizado: exige a escolha do aluno.
  final bool personalizado;

  /// O admin escolhe o professor. Na sessão do professor, o servidor o atribui.
  final bool selecionarProfessor;
  final PessoaAdminItem? alunoInicial;
  final PessoaAdminItem? professorInicial;

  /// Abre a lista para escolher; recebe quem já está escolhido e devolve a
  /// nova escolha, ou nulo se cancelou.
  final Future<PessoaAdminItem?> Function(PessoaAdminItem? atual)?
      onEscolherAluno;
  final Future<PessoaAdminItem?> Function(PessoaAdminItem? atual)?
      onEscolherProfessor;

  /// Texto de apoio sob o nome do treino.
  final String ajudaNome;

  @override
  State<MontarTreinoLivreAdminScreen> createState() =>
      _MontarTreinoLivreAdminScreenState();
}

class _MontarTreinoLivreAdminScreenState
    extends State<MontarTreinoLivreAdminScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nomeController = TextEditingController(
    text: widget.nomeInicial,
  );

  /// Cada linha tem a própria chave: o mesmo exercício pode aparecer duas
  /// vezes no treino, e a chave por `id` quebraria a lista reordenável.
  late final List<_ItemLista> _itens = [
    for (final e in widget.exerciciosIniciais) _ItemLista(e),
  ];

  late TipoTreinoLivreAdmin _tipo =
      widget.tipoInicial ?? TipoTreinoLivreAdmin.resistencia;
  late bool _nenhumTipoMarcado = widget.edicao && widget.tipoInicial == null;
  bool _tipoAlterado = false;
  bool _adicionandoExercicio = false;
  bool _salvando = false;
  late PessoaAdminItem? _aluno = widget.alunoInicial;
  late PessoaAdminItem? _professor = widget.professorInicial;
  bool _mostrarErroPessoas = false;

  @override
  void dispose() {
    _nomeController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant MontarTreinoLivreAdminScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exerciciosIniciais != widget.exerciciosIniciais) {
      _itens
        ..clear()
        ..addAll([for (final e in widget.exerciciosIniciais) _ItemLista(e)]);
    }
  }

  void _reordenar(int indiceAntigo, int indiceNovo) {
    setState(() {
      final item = _itens.removeAt(indiceAntigo);
      _itens.insert(indiceNovo, item);
    });
  }

  /// Tira o exercício da lista. Só vale ao salvar; sair da tela descarta.
  void _remover(int indice) => setState(() => _itens.removeAt(indice));

  Future<void> _editarExercicio(int indice) async {
    final editar = widget.onEditarExercicio;
    if (editar == null) return;
    final atual = _itens[indice];
    final novo = await editar(atual.exercicio);
    if (!mounted || novo == null) return;
    setState(() {
      final posicao = _itens.indexOf(atual);
      if (posicao >= 0) _itens[posicao] = _ItemLista(novo);
    });
  }

  Future<void> _adicionarExercicio() async {
    final selecionar = widget.onAdicionarExercicio;
    if (selecionar == null) {
      _mostrarMensagem('Seleção de exercícios aguardando integração.');
      return;
    }

    setState(() => _adicionandoExercicio = true);
    try {
      final exercicio = await selecionar();
      if (!mounted || exercicio == null) return;
      setState(() => _itens.add(_ItemLista(exercicio)));
    } catch (_) {
      if (!mounted) return;
      _mostrarMensagem(
        'Não foi possível adicionar o exercício. Tente novamente.',
      );
    } finally {
      if (mounted) setState(() => _adicionandoExercicio = false);
    }
  }

  Future<void> _escolherAluno() async {
    final escolher = widget.onEscolherAluno;
    if (escolher == null) return;
    final novo = await escolher(_aluno);
    if (!mounted || novo == null) return;
    setState(() => _aluno = novo);
  }

  Future<void> _escolherProfessor() async {
    final escolher = widget.onEscolherProfessor;
    if (escolher == null) return;
    final novo = await escolher(_professor);
    if (!mounted || novo == null) return;
    setState(() => _professor = novo);
  }

  Future<void> _salvarTreino() async {
    final formularioValido = _formKey.currentState!.validate();
    final faltaPessoa =
        widget.personalizado &&
        (_aluno == null || (widget.selecionarProfessor && _professor == null));
    if (faltaPessoa) setState(() => _mostrarErroPessoas = true);
    if (!formularioValido || faltaPessoa || _salvando) return;

    final salvar = widget.onSalvarTreino;
    if (salvar == null) {
      _mostrarMensagem('Cadastro aguardando integração.');
      return;
    }

    final treino = TreinoLivreAdminDraft(
      nome: _nomeController.text.trim(),
      tipo: _tipo,
      exercicios: List.unmodifiable([for (final i in _itens) i.exercicio]),
      tipoAlterado: _tipoAlterado,
      idAluno: _aluno?.id,
      idProfessor: _professor?.id,
    );

    setState(() => _salvando = true);
    try {
      await salvar(treino);
      if (mounted && ModalRoute.of(context)?.isCurrent != false) {
        _mostrarMensagem(widget.mensagemSalvo);
      }
    } on ApiException catch (erro) {
      if (!mounted) return;
      _mostrarMensagem(
        widget.mensagemErroSalvar?.call(erro) ??
            'Não foi possível salvar o treino. Tente novamente.',
      );
    } catch (_) {
      if (!mounted) return;
      _mostrarMensagem('Não foi possível salvar o treino. Tente novamente.');
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensagem)));
  }

  @override
  Widget build(BuildContext context) {
    final tela = Center(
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
                      label: 'Nome do treino',
                      controller: _nomeController,
                      helper: widget.ajudaNome,
                      textCapitalization: TextCapitalization.sentences,
                      validator: (valor) {
                        if (valor == null || valor.trim().isEmpty) {
                          return 'Informe o nome do treino.';
                        }
                        if (valor.trim().length > 120) {
                          return 'Use até 120 caracteres.';
                        }
                        return null;
                      },
                    ),
                    if (widget.personalizado) ...[
                      const SizedBox(height: 24),
                      CampoSelecao(
                        label: 'Aluno',
                        valor: _aluno?.nome,
                        hint: 'Selecionar aluno',
                        onTap: _escolherAluno,
                        erro: _mostrarErroPessoas && _aluno == null
                            ? 'Escolha o aluno.'
                            : null,
                      ),
                      if (widget.selecionarProfessor) ...[
                        const SizedBox(height: 20),
                        CampoSelecao(
                          label: 'Professor',
                          valor: _professor?.nome,
                          hint: 'Selecionar professor',
                          onTap: _escolherProfessor,
                          erro: _mostrarErroPessoas && _professor == null
                              ? 'Escolha o professor.'
                              : null,
                        ),
                      ],
                    ],
                    const SizedBox(height: 24),
                    const Text(
                      'Tipo do treino',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final tipo in TipoTreinoLivreAdmin.values)
                          _ChipTipoTreino(
                            tipo: tipo,
                            selecionado: !_nenhumTipoMarcado && tipo == _tipo,
                            onTap: () => setState(() {
                              _tipo = tipo;
                              _tipoAlterado = true;
                              _nenhumTipoMarcado = false;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Exercícios',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_itens.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: TextoApoio('Nenhum exercício adicionado.'),
                      )
                    else
                      ReorderableListView(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        onReorderItem: _reordenar,
                        children: [
                          for (var indice = 0; indice < _itens.length; indice++)
                            _LinhaExercicioAdmin(
                              key: _itens[indice].chave,
                              indice: indice,
                              exercicio: _itens[indice].exercicio,
                              onTap: widget.onEditarExercicio != null
                                  ? () => _editarExercicio(indice)
                                  : null,
                              onRemover: widget.edicao ||
                                      widget.onEditarExercicio != null
                                  ? () => _remover(indice)
                                  : null,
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
                        onPressed:
                            _adicionandoExercicio ? null : _adicionarExercicio,
                        child: _adicionandoExercicio
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Adicionar exercício',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                    if (widget.onExcluirTreino != null) ...[
                      const SizedBox(height: 24),
                      LinhaExcluir(
                        rotulo: 'Excluir treino',
                        carregando: widget.excluindo,
                        onPressed: _salvando || widget.excluindo
                            ? null
                            : widget.onExcluirTreino,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            bottomNavigationBar: BarraAcaoInferior(
              texto: _salvando ? 'Salvando...' : widget.textoBotao,
              onPressed: _salvando || widget.excluindo ? null : _salvarTreino,
            ),
          ),
        ),
      );
    return PopScope(
      canPop: !_salvando,
      child: AbsorbPointer(absorbing: _salvando, child: tela),
    );
  }
}

class _ChipTipoTreino extends StatelessWidget {
  const _ChipTipoTreino({
    required this.tipo,
    required this.selecionado,
    required this.onTap,
  });

  final TipoTreinoLivreAdmin tipo;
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
            tipo.rotulo,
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

/// Um exercício na lista, com a chave própria da linha.
class _ItemLista {
  _ItemLista(this.exercicio);

  final ExercicioTreinoLivreAdmin exercicio;
  final Key chave = UniqueKey();
}

class _LinhaExercicioAdmin extends StatelessWidget {
  const _LinhaExercicioAdmin({
    super.key,
    required this.indice,
    required this.exercicio,
    this.onTap,
    this.onRemover,
  });

  final int indice;
  final ExercicioTreinoLivreAdmin exercicio;

  /// Edição: tocar na linha edita séries, repetições e carga.
  final VoidCallback? onTap;

  /// Edição: lixeira que remove o exercício da lista.
  final VoidCallback? onRemover;

  @override
  Widget build(BuildContext context) {
    // Card clicável: encolhe ao pressionar, só com ação.
    return EscalaToque(
      ativo: onTap != null,
      builder: (context, aoPressionar) => Card(
      margin: const EdgeInsets.only(bottom: 2),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      child: InkWell(
        onTap: onTap,
        onHighlightChanged: aoPressionar,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            ReorderableDragStartListener(
              index: indice,
              child: const Icon(Icons.drag_handle, color: Color(0xFF7C8987)),
            ),
            const SizedBox(width: 10),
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
            if (onRemover != null)
              IconButton(
                tooltip: 'Remover exercício',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline, color: corErro),
                onPressed: onRemover,
              ),
          ],
        ),
      ),
      ),
      ),
    );
  }
}
