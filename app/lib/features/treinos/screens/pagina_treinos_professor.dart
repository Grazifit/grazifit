import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/repositorios.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../../inicio/screens/paginas_admin.dart';
import '../../vinculos/screens/novo_vinculo_screen.dart';
import '../../vinculos/state/vinculos_providers.dart';
import '../state/treino_livre_detalhe_admin_state.dart';
import '../state/treinos_livres_admin_state.dart';
import '../state/treinos_providers.dart';
import '../state/treinos_personalizados_admin_state.dart';
import 'montar_treino_livre_admin_screen.dart';
import 'pagina_montar_treino_livre_admin.dart';
import 'pagina_treinos_personalizados_admin.dart';
import 'selecao_pessoa_admin_screen.dart';
import 'treino_livre_detalhe_admin_screen.dart';
import 'treinos_livres_admin_screen.dart';
import 'treinos_personalizados_admin_screen.dart';

bool _semConexao(Object? erro) =>
    erro is ApiException && erro.semResposta && !erro.pendente;

class PaginaTreinosProfessor extends ConsumerStatefulWidget {
  const PaginaTreinosProfessor({super.key});

  @override
  ConsumerState<PaginaTreinosProfessor> createState() =>
      _PaginaTreinosProfessorState();
}

enum _Aba { livres, exercicios, personalizados }

class _PaginaTreinosProfessorState
    extends ConsumerState<PaginaTreinosProfessor> {
  var _aba = _Aba.livres;

  void _abrirAba(_Aba aba) => setState(() => _aba = aba);

  Future<void> _abrirTreino(int id, {required bool livre}) async {
    final aplicado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DetalheTreinoProfessor(id: id, livre: livre),
      ),
    );
    if (mounted && aplicado == true) _abrirAba(_Aba.personalizados);
  }

  Future<void> _novoTreino() async {
    final aplicado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const PaginaMontarTreinoProfessor()),
    );
    if (mounted && aplicado == true) _abrirAba(_Aba.personalizados);
  }

  @override
  Widget build(BuildContext context) => switch (_aba) {
    _Aba.livres => _livres(),
    _Aba.exercicios => PaginaBibliotecaExerciciosAdmin(
      somenteLeitura: true,
      mostrarNavegacaoInferior: false,
      onAbrirTreinosLivres: () => _abrirAba(_Aba.livres),
      onAbrirPersonalizados: () => _abrirAba(_Aba.personalizados),
    ),
    _Aba.personalizados => _personalizados(),
  };

  Widget _livres() {
    final valor = ref.watch(treinosLivresAdminProvider);
    return TreinosLivresAdminScreen(
      estado: valor.when(
        loading: () => EstadoTreinosLivresAdmin.carregando,
        error: (erro, _) => _semConexao(erro)
            ? EstadoTreinosLivresAdmin.semConexao
            : EstadoTreinosLivresAdmin.erro,
        data: (itens) => itens.isEmpty
            ? EstadoTreinosLivresAdmin.vazio
            : EstadoTreinosLivresAdmin.dados,
      ),
      treinos: valor.valueOrNull ?? const [],
      mostrarNavegacaoInferior: false,
      onAbrirTreino: (treino) => _abrirTreino(treino.id, livre: true),
      onAbrirExercicios: () => _abrirAba(_Aba.exercicios),
      onAbrirPersonalizados: () => _abrirAba(_Aba.personalizados),
      onNovoTreino: _novoTreino,
      onTentarNovamente: () => ref.invalidate(treinosLivresAdminProvider),
    );
  }

  Widget _personalizados() {
    final valor = ref.watch(treinosPersonalizadosAdminProvider);
    return TreinosPersonalizadosAdminScreen(
      estado: valor.when(
        loading: () => EstadoTreinosPersonalizadosAdmin.carregando,
        error: (erro, _) => _semConexao(erro)
            ? EstadoTreinosPersonalizadosAdmin.semConexao
            : EstadoTreinosPersonalizadosAdmin.erro,
        data: (itens) => itens.isEmpty
            ? EstadoTreinosPersonalizadosAdmin.vazio
            : EstadoTreinosPersonalizadosAdmin.dados,
      ),
      treinos: valor.valueOrNull ?? const [],
      mostrarNavegacaoInferior: false,
      onAbrirTreino: (treino) => _abrirTreino(treino.id, livre: false),
      onAbrirTreinosLivres: () => _abrirAba(_Aba.livres),
      onAbrirExercicios: () => _abrirAba(_Aba.exercicios),
      onNovoTreino: _novoTreino,
      onTentarNovamente: () =>
          ref.invalidate(treinosPersonalizadosAdminProvider),
    );
  }
}

class DetalheTreinoProfessor extends ConsumerWidget {
  const DetalheTreinoProfessor({super.key, required this.id, required this.livre});

  final int id;
  final bool livre;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = livre
        ? treinoLivreDetalheAdminProvider(id)
        : treinoPersonalizadoDetalheAdminProvider(id);
    final valor = ref.watch(provider);
    final treino = valor.valueOrNull;
    return TreinoLivreDetalheAdminScreen(
      estado: valor.when(
        loading: () => EstadoTreinoLivreDetalheAdmin.carregando,
        error: (erro, _) => _semConexao(erro)
            ? EstadoTreinoLivreDetalheAdmin.semConexao
            : EstadoTreinoLivreDetalheAdmin.erro,
        data: (_) => EstadoTreinoLivreDetalheAdmin.dados,
      ),
      treino: treino,
      textoAcao: 'Usar como base',
      onEditar: !livre || treino == null
          ? null
          : () async {
              final aplicado = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => PaginaMontarTreinoProfessor(modelo: treino),
                ),
              );
              if (context.mounted && aplicado == true) {
                Navigator.of(context).pop(true);
              }
            },
      onAbrirExercicio: (exercicio) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PaginaExercicioDetalheAdmin(
            id: exercicio.id,
            somenteLeitura: true,
          ),
        ),
      ),
      onTentarNovamente: () => ref.invalidate(provider),
    );
  }
}

class PaginaMontarTreinoProfessor extends ConsumerStatefulWidget {
  const PaginaMontarTreinoProfessor({super.key, this.modelo});

  final TreinoLivreDetalheAdminData? modelo;

  @override
  ConsumerState<PaginaMontarTreinoProfessor> createState() =>
      _PaginaMontarTreinoProfessorState();
}

class _PaginaMontarTreinoProfessorState
    extends ConsumerState<PaginaMontarTreinoProfessor> {
  static const _mensagemAplicado = 'Treino aplicado ao aluno.';

  late final _exerciciosIniciais = [
    for (final e
        in widget.modelo?.exercicios ?? const <ExercicioDoTreinoAdminItem>[])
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
  ];

  @override
  Widget build(BuildContext context) => MontarTreinoLivreAdminScreen(
    titulo: 'Montar treino personalizado',
    textoBotao: 'Aplicar treino',
    mensagemSalvo: _mensagemAplicado,
    ajudaNome: 'Disponível para o aluno selecionado',
    personalizado: true,
    selecionarProfessor: false,
    nomeInicial: widget.modelo?.nome,
    tipoInicial: TipoTreinoLivreAdmin.values
        .where((tipo) => tipo.codigo == widget.modelo?.tipo)
        .firstOrNull,
    exerciciosIniciais: _exerciciosIniciais,
    onEscolherAluno: (atual) {
      ref.invalidate(meusAlunosProvider(''));
      return Navigator.of(context).push<PessoaAdminItem>(
        MaterialPageRoute(
          builder: (_) => _SelecaoAlunoProfessor(selecionado: atual?.id),
        ),
      );
    },
    onAdicionarExercicio: () =>
        escolherExercicioParaTreino(context, somenteLeitura: true),
    onEditarExercicio: (exercicio) =>
        editarDadosDoExercicioNoTreino(context, exercicio),
    mensagemErroSalvar: mensagemDoErro,
    onSalvarTreino: (draft) async {
      await Repositorios.treinosProfessor.criarTreinoPersonalizado(
        nome: draft.nome,
        tipo: draft.tipo.codigo,
        idAluno: draft.idAluno!,
        exercicios: exerciciosParaRepositorio(draft.exercicios),
      );
      if (!context.mounted) return;
      ref.invalidate(treinosPersonalizadosAdminProvider);
      ref.invalidate(treinosDoAlunoProvider(draft.idAluno!));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(_mensagemAplicado)));
      Navigator.of(context).pop(true);
    },
  );
}

class _SelecaoAlunoProfessor extends ConsumerWidget {
  const _SelecaoAlunoProfessor({required this.selecionado});

  final int? selecionado;

  Future<void> _vincularAluno(BuildContext context, WidgetRef ref) async {
    final vinculou = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const NovoVinculoScreen()));
    if (vinculou != true || !context.mounted) return;
    ref.invalidate(meusAlunosProvider);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Aluno vinculado.')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final valor = ref.watch(meusAlunosProvider(''));
    return SelecaoPessoaAdminScreen(
      titulo: 'Selecionar aluno',
      hintBusca: 'Buscar aluno',
      estado: valor.when(
        skipLoadingOnRefresh: false,
        loading: () => EstadoSelecaoPessoaAdmin.carregando,
        error: (erro, _) => _semConexao(erro)
            ? EstadoSelecaoPessoaAdmin.semConexao
            : EstadoSelecaoPessoaAdmin.erro,
        data: (itens) => itens.isEmpty
            ? EstadoSelecaoPessoaAdmin.vazio
            : EstadoSelecaoPessoaAdmin.dados,
      ),
      pessoas: [
        for (final aluno in valor.valueOrNull ?? const [])
          PessoaAdminItem(id: aluno.idAluno, nome: aluno.alunoNome),
      ],
      selecionadoId: selecionado,
      onSelecionar: (pessoa) => Navigator.of(context).pop(pessoa),
      onTentarNovamente: () => ref.invalidate(meusAlunosProvider('')),
      onVincularAluno: () => _vincularAluno(context, ref),
    );
  }
}
