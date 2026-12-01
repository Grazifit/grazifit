import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/dtos/aula_rotulos.dart';
import 'package:shared/dtos/aula_serializer.dart' show dataParaJson;
import 'package:shared/erros/codigo_erro.dart';


import '../../../core/data/repositorios.dart';
import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/esqueleto_cards.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../../../core/network/mensagem_erro.dart';
import '../../aulas/data/aula_avulsa_admin_data.dart';
import '../../aulas/data/aulas_admin_data.dart';
import '../../aulas/data/aulas_professor_repository.dart';
import '../../aulas/screens/aula_avulsa_admin_screen.dart';
import '../../aulas/screens/detalhe_aula_screen.dart';
import '../../aulas/screens/tela_aulas_admin.dart';
import '../../cronogramas/data/cronogramas_admin_data.dart';
import '../../cronogramas/screens/cronogramas_admin_screen.dart';
import '../../cronogramas/screens/form_cronograma_admin_screen.dart';
import '../../exercicios/screens/biblioteca_exercicios_admin_screen.dart';
import '../../exercicios/screens/exercicio_detalhe_admin_screen.dart';
import '../../exercicios/screens/novo_exercicio_admin_screen.dart';
import '../../exercicios/state/biblioteca_exercicios_admin_state.dart';
import '../../exercicios/state/exercicio_detalhe_admin_state.dart';
import '../../exercicios/state/novo_exercicio_admin_form_state.dart';
import '../../pessoas/data/usuarios_admin_data.dart';
import '../../pessoas/screens/cadastro_professor_screen.dart';
import '../../pessoas/screens/criar_cadastro_aluno.dart';
import '../../pessoas/screens/editar_professor_admin_screen.dart';
import '../../pessoas/screens/tela_usuarios_admin.dart';
import '../../treinos/screens/treino_livre_detalhe_admin_screen.dart';
import '../../treinos/screens/pagina_montar_treino_livre_admin.dart';
import '../../treinos/screens/pagina_treinos_personalizados_admin.dart';
import '../../treinos/screens/treinos_livres_admin_screen.dart';
import '../../treinos/state/treino_livre_detalhe_admin_state.dart';
import '../../treinos/state/treinos_livres_admin_state.dart';
import '../../vinculos/screens/vinculos_admin_screen.dart';
import '../data/inicio_admin_data.dart';
import 'tela_inicio_admin.dart';

final inicioAdminProvider = FutureProvider.autoDispose<InicioAdminData>(
  (ref) => Repositorios.admin.buscarInicio(),
);

/// Aba, filtro e página da tela Pessoas. Mudar qualquer um recarrega a lista.
final categoriaUsuariosAdminProvider =
    StateProvider.autoDispose<CategoriaUsuariosAdmin>(
  (ref) => CategoriaUsuariosAdmin.alunos,
);
final filtroUsuariosAdminProvider = StateProvider.autoDispose<FiltroUsuariosAdmin>(
  (ref) => FiltroUsuariosAdmin.ativos,
);
final paginaUsuariosAdminProvider = StateProvider.autoDispose<int>((ref) => 1);

final usuariosAdminProvider =
    FutureProvider.autoDispose<UsuariosAdminData>((ref) {
  final ativos =
      ref.watch(filtroUsuariosAdminProvider) == FiltroUsuariosAdmin.ativos;
  final pagina = ref.watch(paginaUsuariosAdminProvider);
  // Só a aba ativa é buscada.
  return ref.watch(categoriaUsuariosAdminProvider) ==
          CategoriaUsuariosAdmin.professores
      ? Repositorios.admin.buscarProfessores(pagina: pagina, ativo: ativos)
      : Repositorios.admin.buscarUsuarios(pagina: pagina, ativo: ativos);
});

/// Dia exibido na aba "Aulas" (começa em hoje).
final diaAulasAdminProvider = StateProvider<DateTime>((ref) {
  final agora = DateTime.now();
  return DateTime(agora.year, agora.month, agora.day);
});

final aulasAdminProvider =
    FutureProvider.autoDispose<List<AulaListaAdminData>>(
  (ref) => Repositorios.admin.buscarAulas(ref.watch(diaAulasAdminProvider)),
);

final professoresAulaAvulsaProvider =
    FutureProvider.autoDispose<List<ProfessorAulaAvulsaOpcao>>(
  (ref) => Repositorios.admin.buscarProfessoresAtivos(),
);

final treinosLivresAdminProvider =
    FutureProvider.autoDispose<List<TreinoLivreAdminItem>>(
  (ref) => Repositorios.admin.buscarTreinosLivres(),
);

final exerciciosAdminProvider =
    FutureProvider.autoDispose<List<ExercicioBibliotecaAdminItem>>(
  (ref) => Repositorios.admin.buscarExercicios(),
);

final exercicioDetalheAdminProvider =
    FutureProvider.autoDispose.family<ExercicioDetalheAdminItem, int>(
  (ref, id) => Repositorios.admin.buscarExercicio(id),
);

final treinoLivreDetalheAdminProvider = FutureProvider.autoDispose
    .family<TreinoLivreDetalheAdminData, int>(
  (ref, id) => Repositorios.admin.buscarTreinoLivre(id),
);

bool _semRede(Object? e) => e is ApiException && e.semResposta && !e.pendente;

/// Recarrega tudo o que exibe aulas. A aba "Aulas" e o "Início" ficam
/// montados ao mesmo tempo (`NavegacaoAbas`), então criar, editar ou cancelar
/// uma aula precisa invalidar os dois; senão o Início só atualiza ao relogar.
void _recarregarAulasAdmin(WidgetRef ref) {
  ref.invalidate(aulasAdminProvider);
  ref.invalidate(inicioAdminProvider);
}

/// Liga a tela de Início do admin ao repositório: traduz o `AsyncValue` em
/// `estado` + `dados`.
class PaginaInicioAdmin extends ConsumerWidget {
  const PaginaInicioAdmin({
    super.key,
    this.mostrarNavegacaoInferior = true,
    this.onNavegar,
  });

  final bool mostrarNavegacaoInferior;
  final ValueChanged<DestinoInicioAdmin>? onNavegar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(inicioAdminProvider);
    final estado = v.isLoading && !v.hasValue
        ? EstadoInicioAdmin.carregando
        : v.hasError
            ? (_semRede(v.error)
                ? EstadoInicioAdmin.semConexao
                : EstadoInicioAdmin.erro)
            // Sem aulas hoje, o painel ainda mostra os indicadores; a lista
            // de aulas exibe o próprio estado vazio.
            : EstadoInicioAdmin.dados;

    return TelaInicioAdmin(
      dados: v.valueOrNull ?? InicioAdminData.vazio,
      estado: estado,
      mostrarNavegacaoInferior: mostrarNavegacaoInferior,
      onNavegar: onNavegar,
      onTentarNovamente: () => ref.invalidate(inicioAdminProvider),
    );
  }
}

/// Idem, para a tela "Pessoas" do admin.
class PaginaUsuariosAdmin extends ConsumerWidget {
  const PaginaUsuariosAdmin({
    super.key,
    this.mostrarNavegacaoInferior = true,
    this.onNavegar,
  });

  final bool mostrarNavegacaoInferior;
  final ValueChanged<DestinoUsuariosAdmin>? onNavegar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(usuariosAdminProvider);
    final categoria = ref.watch(categoriaUsuariosAdminProvider);
    final filtro = ref.watch(filtroUsuariosAdminProvider);
    final pagina = ref.watch(paginaUsuariosAdminProvider);
    final estado = v.isLoading
        ? EstadoUsuariosAdmin.carregando
        : v.hasError
            ? (_semRede(v.error)
                ? EstadoUsuariosAdmin.semConexao
                : EstadoUsuariosAdmin.erro)
            // Lista vazia cai em "dados": a tela escolhe a mensagem pelo filtro.
            : EstadoUsuariosAdmin.dados;

    return TelaUsuariosAdmin(
      dados: v.valueOrNull ?? UsuariosAdminData.vazio,
      estado: estado,
      categoria: categoria,
      filtro: filtro,
      pagina: pagina,
      // Trocar de aba volta à página 1 e mantém o filtro.
      onMudarCategoria: (nova) {
        ref.read(paginaUsuariosAdminProvider.notifier).state = 1;
        ref.read(categoriaUsuariosAdminProvider.notifier).state = nova;
      },
      // Trocar o filtro volta à página 1.
      onMudarFiltro: (novo) {
        ref.read(paginaUsuariosAdminProvider.notifier).state = 1;
        ref.read(filtroUsuariosAdminProvider.notifier).state = novo;
      },
      onMudarPagina: (nova) =>
          ref.read(paginaUsuariosAdminProvider.notifier).state = nova,
      mostrarNavegacaoInferior: mostrarNavegacaoInferior,
      onNavegar: onNavegar,
      onTentarNovamente: () => ref.invalidate(usuariosAdminProvider),
      onNovoAluno: () => _abrirCadastro(
        context,
        ref,
        const CriarCadastroAlunoScreen(criacao: true),
      ),
      onNovoProfessor: () =>
          _abrirCadastro(context, ref, const CadastroProfessorScreen()),
      onAbrirAluno: (id) => _abrirCadastro(
        context,
        ref,
        CriarCadastroAlunoScreen(idAluno: id),
      ),
      onAbrirProfessor: (id) => _abrirCadastro(
        context,
        ref,
        EditarProfessorAdminScreen(idProfessor: id),
      ),
      // Ao voltar, o professor do aluno no subtítulo pode ter mudado.
      onAbrirVinculos: () =>
          _abrirCadastro(context, ref, const VinculosAdminScreen()),
    );
  }

  /// Abre a tela de cadastro ou edição. Ao voltar, a lista volta à página 1
  /// e recarrega com o filtro atual.
  Future<void> _abrirCadastro(
    BuildContext context,
    WidgetRef ref,
    Widget tela,
  ) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => tela,
    ));
    if (!context.mounted) return;
    ref.read(paginaUsuariosAdminProvider.notifier).state = 1;
    ref.invalidate(usuariosAdminProvider);
  }
}

/// Liga a aba "Aulas" do admin ao repositório.
class PaginaAulasAdmin extends ConsumerWidget {
  const PaginaAulasAdmin({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dia = ref.watch(diaAulasAdminProvider);
    final v = ref.watch(aulasAdminProvider);
    // `isLoading` (e não só "sem valor"): ao trocar de dia, não mostrar a
    // lista do dia anterior enquanto a nova carrega.
    final estado = v.isLoading
        ? EstadoAulasAdmin.carregando
        : v.hasError
            ? (_semRede(v.error)
                ? EstadoAulasAdmin.semConexao
                : EstadoAulasAdmin.erro)
            : EstadoAulasAdmin.dados;

    return TelaAulasAdmin(
      dia: dia,
      estado: estado,
      aulas: v.valueOrNull ?? const [],
      onMudarDia: (delta) => ref.read(diaAulasAdminProvider.notifier).state =
          DateTime(dia.year, dia.month, dia.day + delta),
      onTentarNovamente: () => ref.invalidate(aulasAdminProvider),
      onNovaAulaAvulsa: () => _abrirAulaAvulsa(context, ref),
      onAbrirAula: (id) => _abrirDetalhe(context, ref, id),
    );
  }

  /// Ao voltar do detalhe, a lista recarrega (a aula pode ter sido cancelada ou editada).
  Future<void> _abrirDetalhe(BuildContext context, WidgetRef ref, int id) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => DetalheAulaScreen(
        idAula: id,
        onEditar: (detalhe) => _editarAula(context, detalhe),
      ),
    ));
    if (!context.mounted) return;
    _recarregarAulasAdmin(ref);
  }

  Future<void> _editarAula(
    BuildContext context,
    AulaProfessorDetalhe detalhe,
  ) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PaginaEditarAulaAdmin(detalhe: detalhe),
    ));
  }

  /// Ao criar, a lista vai para o dia da aula criada e recarrega.
  Future<void> _abrirAulaAvulsa(BuildContext context, WidgetRef ref) async {
    final dia = await Navigator.of(context).push(MaterialPageRoute<DateTime>(
      builder: (_) => const PaginaAulaAvulsaAdmin(),
    ));
    if (dia == null || !context.mounted) return;
    ref.read(diaAulasAdminProvider.notifier).state =
        DateTime(dia.year, dia.month, dia.day);
    _recarregarAulasAdmin(ref);
  }
}

/// Formulário de aula avulsa ligado ao repositório; fecha com o dia da aula.
class PaginaAulaAvulsaAdmin extends ConsumerWidget {
  const PaginaAulaAvulsaAdmin({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(professoresAulaAvulsaProvider);
    final professores = v.valueOrNull ?? const <ProfessorAulaAvulsaOpcao>[];
    final estado = v.isLoading
        ? EstadoProfessoresAulaAvulsa.carregando
        : v.hasError
            ? (_semRede(v.error)
                ? EstadoProfessoresAulaAvulsa.semConexao
                : EstadoProfessoresAulaAvulsa.erro)
            : professores.isEmpty
                ? EstadoProfessoresAulaAvulsa.vazio
                : EstadoProfessoresAulaAvulsa.dados;

    return AulaAvulsaAdminScreen(
      professores: professores,
      estadoProfessores: estado,
      onTentarNovamente: () => ref.invalidate(professoresAulaAvulsaProvider),
      onSalvar: (aula) async {
        await Repositorios.admin.criarAula(aula);
        if (context.mounted) Navigator.of(context).pop(aula.data);
      },
      onSalvarRecorrencia: (aula, diasSemana, dataFim) async {
        await ref.read(apiClientProvider).post('/cronogramas', {
          'id_professor': aula.professorId,
          'categoria': aula.categoria,
          'hora_inicio': aula.horaInicio,
          'hora_fim': aula.horaFim,
          'vagas_maxima': aula.vagasMaxima,
          'data_inicio': aula.data.toIso8601String().substring(0, 10),
          'data_fim': dataFim?.toIso8601String().substring(0, 10),
          'dias_semana': diasSemana,
        });
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cronograma semanal salvo.')),
        );
        final diasAtePrimeiraAula = diasSemana
            .map((dia) => (dia - aula.data.weekday) % 7)
            .reduce((a, b) => a < b ? a : b);
        Navigator.of(context).pop(
          DateUtils.addDaysToDate(aula.data, diasAtePrimeiraAula),
        );
      },
    );
  }
}

/// Edição de aula: formulário preenchido com a aula; fecha ao salvar.
class PaginaEditarAulaAdmin extends ConsumerWidget {
  const PaginaEditarAulaAdmin({super.key, required this.detalhe});

  final AulaProfessorDetalhe detalhe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(professoresAulaAvulsaProvider);
    final aula = detalhe.aula;
    final ativos = v.valueOrNull ?? const <ProfessorAulaAvulsaOpcao>[];
    // O professor atual entra mesmo que esteja inativo, para o campo não ficar vazio.
    final professores = [
      ...ativos,
      if (!ativos.any((p) => p.id == aula.idProfessor!))
        ProfessorAulaAvulsaOpcao(id: aula.idProfessor!, nome: aula.professor),
    ];
    final estado = v.isLoading
        ? EstadoProfessoresAulaAvulsa.carregando
        : v.hasError
            ? (_semRede(v.error)
                ? EstadoProfessoresAulaAvulsa.semConexao
                : EstadoProfessoresAulaAvulsa.erro)
            : EstadoProfessoresAulaAvulsa.dados;

    return AulaAvulsaAdminScreen(
      professores: professores,
      estadoProfessores: estado,
      onTentarNovamente: () => ref.invalidate(professoresAulaAvulsaProvider),
      // TODO(produto): confirmar o título e o texto do botão de edição (Figma não tem).
      titulo: 'Editar aula',
      textoAcao: 'Salvar',
      travarDataHorarioProfessor: detalhe.totalAlunos > 0,
      mensagemDeErro: mensagemDoErroEdicaoAula,
      onEditarCronograma: aula.idCronograma == null
          ? null
          : () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => _EditarCronograma(
                id: aula.idCronograma!,
                nomeProfessor: aula.professor,
              ),
            )),
      inicial: NovaAulaAvulsaAdmin(
        data: DateTime.parse(detalhe.data),
        horaInicio: aula.horaInicio!,
        horaFim: aula.horaFim!,
        professorId: aula.idProfessor!,
        tipo: TipoAulaAvulsaAdmin.values.firstWhere(
          (t) => t.codigo == aula.codigoTipo,
        ),
        categoria: aula.codigoCategoria!,
        vagasMaxima: aula.vagasTotais,
      ),
      onSalvar: (nova) async {
        await Repositorios.admin.atualizarAula(aula.idAula, nova);
        if (context.mounted) Navigator.of(context).pop();
      },
    );
  }
}

final _cronogramaDaAulaProvider = FutureProvider.autoDispose.family<
    ({NovaAulaAvulsaAdmin aula, List<int> diasSemana, DateTime? dataFim}), int>(
  (ref, id) async {
    final json = await ref.watch(apiClientProvider).get('/cronogramas/$id');
    final dataFim = json['data_fim'] as String?;
    return (
      aula: NovaAulaAvulsaAdmin(
        data: DateTime.parse(json['data_inicio'] as String),
        horaInicio: json['hora_inicio'] as String,
        horaFim: json['hora_fim'] as String,
        professorId: json['id_professor'] as int,
        tipo: TipoAulaAvulsaAdmin.emGrupo,
        categoria: json['categoria'] as String,
        vagasMaxima: json['vagas_maxima'] as int,
      ),
      diasSemana: (json['dias_semana'] as List).cast<int>(),
      dataFim: dataFim == null ? null : DateTime.parse(dataFim),
    );
  },
);

class _EditarCronograma extends ConsumerWidget {
  const _EditarCronograma({required this.id, this.nomeProfessor});

  final int id;
  final String? nomeProfessor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const titulo = 'Editar cronograma';
    final professor = nomeProfessor;
    final professores = professor == null
        ? ref.watch(professoresAulaAvulsaProvider).valueOrNull ?? const <ProfessorAulaAvulsaOpcao>[]
        : const <ProfessorAulaAvulsaOpcao>[];
    final provider = _cronogramaDaAulaProvider(id);
    return ref.watch(provider).when(
      loading: () => Scaffold(
        appBar: appBarInterna(context, titulo),
        // Formulário ainda sem dados: skeleton no lugar do círculo.
        body: const EsqueletoCards(rotulo: 'Carregando cronograma'),
      ),
      error: (erro, _) => Scaffold(
        appBar: appBarInterna(context, titulo),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  erro is ApiException ? mensagemDoErro(erro) : mensagemErroGeral,
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed: () => ref.invalidate(provider),
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (cronograma) => AulaAvulsaAdminScreen(
        titulo: titulo,
        textoAcao: 'Salvar cronograma',
        inicial: cronograma.aula,
        recorrenciaInicial: (
          diasSemana: cronograma.diasSemana,
          dataFim: cronograma.dataFim,
        ),
        professores: [
          ProfessorAulaAvulsaOpcao(
            id: cronograma.aula.professorId,
            nome: professor ?? professores
                .where((p) => p.id == cronograma.aula.professorId)
                .firstOrNull?.nome ?? 'Professor #${cronograma.aula.professorId}',
          ),
        ],
        estadoProfessores: EstadoProfessoresAulaAvulsa.dados,
        onSalvarRecorrencia: (nova, diasSemana, dataFim) async {
          await ref.read(apiClientProvider).patch('/cronogramas/$id', {
            'hora_inicio': nova.horaInicio,
            'hora_fim': nova.horaFim,
            'vagas_maxima': nova.vagasMaxima,
            'data_fim': dataFim == null ? null : dataParaJson(dataFim),
            'dias_semana': diasSemana,
          });
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cronograma atualizado.')),
          );
          Navigator.of(context).pop();
        },
      ),
    );
  }
}

final _cronogramasAtivosProvider =
    FutureProvider.autoDispose<CronogramasAdminData>((ref) async {
      final api = ref.watch(apiClientProvider);
      final cronogramas = <CronogramaResumoAdmin>[];
      while (true) {
        final pagina = await api.get('/cronogramas', query: {
          'status': 'true',
          'limit': '100',
          'offset': '${cronogramas.length}',
        });
        final itens = (pagina['itens'] as List).cast<Map<String, dynamic>>();
        for (final cronograma in itens) {
          cronogramas.add(CronogramaResumoAdmin(
            id: cronograma['id_cronograma'] as int,
            nome: rotuloCategoriaAula(cronograma['categoria'] as String),
            resumo: '${cronograma['hora_inicio']} – ${cronograma['hora_fim']}',
          ));
        }
        final total = pagina['total'] as int;
        if (itens.isEmpty || cronogramas.length >= total) {
          return CronogramasAdminData(totalAtivos: total, itens: cronogramas);
        }
      }
    });

class PaginaCronogramasAdmin extends ConsumerWidget {
  const PaginaCronogramasAdmin({super.key});

  Future<void> _abrir(BuildContext context, WidgetRef ref, Widget tela) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => tela));
    if (!context.mounted) return;
    ref.invalidate(_cronogramasAtivosProvider);
    _recarregarAulasAdmin(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultado = ref.watch(_cronogramasAtivosProvider);
    return CronogramasAdminScreen(
      dados: resultado.valueOrNull ?? CronogramasAdminData.vazio,
      estado: resultado.when(
        loading: () => EstadoCronogramasAdmin.carregando,
        error: (erro, _) => _semRede(erro)
            ? EstadoCronogramasAdmin.semConexao
            : EstadoCronogramasAdmin.erro,
        data: (dados) => dados.itens.isEmpty
            ? EstadoCronogramasAdmin.vazio
            : EstadoCronogramasAdmin.dados,
      ),
      onTentarNovamente: () => ref.invalidate(_cronogramasAtivosProvider),
      onNovoCronograma: () => _abrir(context, ref, const _NovoCronogramaAdmin()),
      onSelecionarCronograma: (item) =>
          _abrir(context, ref, _EditarCronograma(id: item.id)),
    );
  }
}

class _NovoCronogramaAdmin extends ConsumerStatefulWidget {
  const _NovoCronogramaAdmin();

  @override
  ConsumerState<_NovoCronogramaAdmin> createState() => _NovoCronogramaAdminState();
}

class _NovoCronogramaAdminState extends ConsumerState<_NovoCronogramaAdmin> {
  bool _salvando = false;

  Future<void> _salvar(NovoCronogramaAdmin cronograma) async {
    if (_salvando) return;
    setState(() => _salvando = true);
    try {
      await ref.read(apiClientProvider).post('/cronogramas', {
        'id_professor': cronograma.professorId,
        'categoria': cronograma.categoria.codigo,
        'hora_inicio': cronograma.horaInicio,
        'hora_fim': cronograma.horaFim,
        'vagas_maxima': cronograma.vagasMaxima,
        'data_inicio': dataParaJson(cronograma.dataInicio),
        'dias_semana': cronograma.diasSemana,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cronograma semanal salvo.')),
      );
      Navigator.of(context).pop();
    } on ApiException catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensagemDoErro(erro))),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ref.watch(professoresAulaAvulsaProvider).when(
      loading: () => Scaffold(
        appBar: appBarInterna(context, 'Novo cronograma'),
        body: const EsqueletoCards(rotulo: 'Carregando professores'),
      ),
      error: (erro, _) => Scaffold(
        appBar: appBarInterna(context, 'Novo cronograma'),
        body: Center(
          child: TextButton(
            onPressed: () => ref.invalidate(professoresAulaAvulsaProvider),
            child: const Text('Não foi possível carregar os professores. Tentar novamente'),
          ),
        ),
      ),
      data: (professores) => PopScope(
        canPop: !_salvando,
        child: AbsorbPointer(
          absorbing: _salvando,
          child: FormCronogramaAdminScreen(
            professores: [
              for (final professor in professores)
                ProfessorCronogramaOpcao(id: professor.id, nome: professor.nome),
            ],
            onSalvar: _salvar,
          ),
        ),
      ),
    );
  }
}

/// Texto do erro ao editar: `REGISTRO_EM_USO` vem da trava de agendamentos,
/// não de remoção, então não usa o texto de [mensagemDoErro].
String mensagemDoErroEdicaoAula(ApiException erro) =>
    erro.codigoErro == CodigoErro.registroEmUso
        // TODO(produto): texto de REGISTRO_EM_USO na edição (Figma não tem).
        ? 'Com alunos agendados, data, horário e professor não mudam, e as vagas não podem ficar abaixo da ocupação.'
        : mensagemDoErro(erro);

/// Liga a aba "Treinos" do admin (treinos livres) ao repositório. Tocar num
/// treino abre o detalhe; "Exercícios" abre a biblioteca.
class PaginaTreinosLivresAdmin extends ConsumerWidget {
  const PaginaTreinosLivresAdmin({super.key, this.onNavegar});

  /// Troca de aba na casca quando o Admin sai da biblioteca de exercícios
  /// pelo rodapé (0 Início, 1 Pessoas, 2 Aulas).
  final ValueChanged<int>? onNavegar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(treinosLivresAdminProvider);
    final estado = v.isLoading && !v.hasValue
        ? EstadoTreinosLivresAdmin.carregando
        : v.hasError
            ? (_semRede(v.error)
                ? EstadoTreinosLivresAdmin.semConexao
                : EstadoTreinosLivresAdmin.erro)
            : (v.value?.isEmpty ?? true)
                ? EstadoTreinosLivresAdmin.vazio
                : EstadoTreinosLivresAdmin.dados;

    return TreinosLivresAdminScreen(
      estado: estado,
      treinos: v.valueOrNull ?? const [],
      mostrarNavegacaoInferior: false,
      onAbrirTreino: (treino) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PaginaTreinoLivreDetalheAdmin(id: treino.id),
        ),
      ),
      onAbrirExercicios: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PaginaBibliotecaExerciciosAdmin(onNavegar: onNavegar),
        ),
      ),
      onAbrirPersonalizados: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PaginaTreinosPersonalizadosAdmin(onNavegar: onNavegar),
        ),
      ),
      onNovoTreino: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const PaginaMontarTreinoLivreAdmin(),
        ),
      ),
      onTentarNovamente: () => ref.invalidate(treinosLivresAdminProvider),
    );
  }
}

/// Liga a biblioteca de exercícios ao repositório. Tocar num exercício abre o
/// detalhe.
///
/// Com [modoSelecao] (usado ao montar um treino), tocar num exercício fecha a
/// página devolvendo o item, e o botão de novo exercício não aparece.
class PaginaBibliotecaExerciciosAdmin extends ConsumerWidget {
  const PaginaBibliotecaExerciciosAdmin({
    super.key,
    this.modoSelecao = false,
    this.onNavegar,
    this.somenteLeitura = false,
    this.mostrarNavegacaoInferior = true,
    this.onAbrirTreinosLivres,
    this.onAbrirPersonalizados,
  });

  final bool modoSelecao;
  final bool somenteLeitura;
  final bool mostrarNavegacaoInferior;
  final VoidCallback? onAbrirTreinosLivres;
  final VoidCallback? onAbrirPersonalizados;

  /// Troca de aba na casca quando o Admin sai pelo rodapé (0 Início, 1 Pessoas,
  /// 2 Aulas). Sem ele, o rodapé só fecha a página.
  final ValueChanged<int>? onNavegar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(exerciciosAdminProvider);
    final estado = v.isLoading && !v.hasValue
        ? EstadoBibliotecaExerciciosAdmin.carregando
        : v.hasError
            ? (_semRede(v.error)
                ? EstadoBibliotecaExerciciosAdmin.semConexao
                : EstadoBibliotecaExerciciosAdmin.erro)
            : (v.value?.isEmpty ?? true)
                ? EstadoBibliotecaExerciciosAdmin.vazio
                : EstadoBibliotecaExerciciosAdmin.dados;

    return BibliotecaExerciciosAdminScreen(
      estado: estado,
      exercicios: v.valueOrNull ?? const [],
      mostrarNavegacaoInferior: mostrarNavegacaoInferior && !modoSelecao,
      modoSelecao: modoSelecao,
      // Já estamos dentro da aba Treinos: voltar leva à lista de treinos.
      onAbrirTreinosLivres:
          onAbrirTreinosLivres ?? () => Navigator.of(context).maybePop(),
      onAbrirPersonalizados: onAbrirPersonalizados ??
          () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      PaginaTreinosPersonalizadosAdmin(onNavegar: onNavegar),
                ),
              ),
      // Outra aba do rodapé: a casca troca de aba e as telas abertas por cima
      // dela se fecham. Na seleção de exercício (montar treino), só cancela.
      onNavegar: (indice) => navegarPeloRodape(
        context,
        indice,
        onNavegar: modoSelecao ? null : onNavegar,
      ),
      onSelecionarExercicio: (exercicio) => modoSelecao
          ? Navigator.of(context).pop(exercicio)
          : Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PaginaExercicioDetalheAdmin(
                  id: exercicio.id,
                  somenteLeitura: somenteLeitura,
                ),
              ),
            ),
      onNovoExercicio: modoSelecao || somenteLeitura
          ? null
          : () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PaginaNovoExercicioAdmin(),
                ),
              ),
      onTentarNovamente: () => ref.invalidate(exerciciosAdminProvider),
    );
  }
}

/// Detalhe de um exercício (Admin), carregado por `GET /exercicio/:id`.
class PaginaExercicioDetalheAdmin extends ConsumerWidget {
  const PaginaExercicioDetalheAdmin({
    super.key,
    required this.id,
    this.somenteLeitura = false,
  });

  final int id;
  final bool somenteLeitura;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(exercicioDetalheAdminProvider(id));
    final estado = v.isLoading && !v.hasValue
        ? EstadoExercicioDetalheAdmin.carregando
        : v.hasError
            ? (_semRede(v.error)
                ? EstadoExercicioDetalheAdmin.semConexao
                : EstadoExercicioDetalheAdmin.erro)
            : EstadoExercicioDetalheAdmin.dados;

    final exercicio = v.valueOrNull;
    return ExercicioDetalheAdminScreen(
      estado: estado,
      exercicio: exercicio,
      onTentarNovamente: () => ref.invalidate(exercicioDetalheAdminProvider(id)),
      onEditar: exercicio == null || somenteLeitura
          ? null
          : () async {
              final navigator = Navigator.of(context);
              final resultado = await navigator.push<_ResultadoEdicaoExercicio>(
                MaterialPageRoute(
                  builder: (_) => PaginaEditarExercicioAdmin(exercicio: exercicio),
                ),
              );
              // Excluído: o detalhe não tem mais o que mostrar.
              if (resultado == _ResultadoEdicaoExercicio.excluido) {
                navigator.pop();
              }
            },
    );
  }
}

/// Detalhe de um treino livre (Admin), carregado por
/// `GET /treinos/livres/:id`. Tocar num exercício abre o detalhe dele.
class PaginaTreinoLivreDetalheAdmin extends ConsumerWidget {
  const PaginaTreinoLivreDetalheAdmin({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(treinoLivreDetalheAdminProvider(id));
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
      onEditar: treino == null
          ? null
          : () async {
              final navigator = Navigator.of(context);
              final resultado = await navigator.push<ResultadoEdicaoTreinoLivre>(
                MaterialPageRoute(
                  builder: (_) => PaginaEditarTreinoLivreAdmin(treino: treino),
                ),
              );
              // Excluído: o detalhe não tem mais o que mostrar.
              if (resultado == ResultadoEdicaoTreinoLivre.excluido) {
                navigator.pop();
              }
            },
      onAbrirExercicio: (exercicio) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PaginaExercicioDetalheAdmin(id: exercicio.id),
        ),
      ),
      onTentarNovamente: () =>
          ref.invalidate(treinoLivreDetalheAdminProvider(id)),
    );
  }
}

/// Cadastro de exercício (Admin): envia `POST /exercicio`, mostra o erro pelo
/// `codigo` e, no sucesso, atualiza a biblioteca e volta.
class PaginaNovoExercicioAdmin extends ConsumerStatefulWidget {
  const PaginaNovoExercicioAdmin({super.key});

  @override
  ConsumerState<PaginaNovoExercicioAdmin> createState() =>
      _PaginaNovoExercicioAdminState();
}

class _PaginaNovoExercicioAdminState
    extends ConsumerState<PaginaNovoExercicioAdmin> {
  bool _salvando = false;

  Future<void> _salvar(NovoExercicioAdminInput dados) async {
    if (_salvando) return;
    setState(() => _salvando = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await Repositorios.admin.criarExercicio(dados);
      if (!mounted) return;
      ref.invalidate(exerciciosAdminProvider);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Exercício cadastrado.')));
      navigator.pop();
    } on ApiException catch (erro) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(mensagemDoErro(erro))));
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_salvando,
      child: NovoExercicioAdminScreen(salvando: _salvando, onSalvar: _salvar),
    );
  }
}

/// Sai de uma tela aberta por cima da casca do Admin pelo rodapé: avisa a casca
/// (que troca de aba) e fecha as telas empilhadas até chegar a ela. Sem
/// [onNavegar], só fecha a tela atual.
void navegarPeloRodape(
  BuildContext context,
  int indice, {
  ValueChanged<int>? onNavegar,
}) {
  if (onNavegar == null) {
    Navigator.of(context).maybePop();
    return;
  }
  onNavegar(indice);
  Navigator.of(context).popUntil((rota) => rota.isFirst);
}

enum _ResultadoEdicaoExercicio { salvo, excluido }

/// Edição de exercício (Admin): `PATCH /exercicio/:id` e `DELETE
/// /exercicio/:id`. Mostra o erro pelo `codigo`; ao salvar, atualiza o detalhe
/// e a biblioteca e volta. Ao excluir (com confirmação), a página fecha
/// avisando o detalhe, que também fecha.
class PaginaEditarExercicioAdmin extends ConsumerStatefulWidget {
  const PaginaEditarExercicioAdmin({super.key, required this.exercicio});

  final ExercicioDetalheAdminItem exercicio;

  @override
  ConsumerState<PaginaEditarExercicioAdmin> createState() =>
      _PaginaEditarExercicioAdminState();
}

class _PaginaEditarExercicioAdminState
    extends ConsumerState<PaginaEditarExercicioAdmin> {
  bool _salvando = false;
  bool _excluindo = false;

  void _avisar(String mensagem) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensagem)));
  }

  void _atualizarListas() {
    ref.invalidate(exercicioDetalheAdminProvider(widget.exercicio.id));
    ref.invalidate(exerciciosAdminProvider);
    // O nome e a dificuldade aparecem também no detalhe dos treinos livres.
    ref.invalidate(treinoLivreDetalheAdminProvider);
  }

  Future<void> _salvar(NovoExercicioAdminInput dados) async {
    if (_salvando || _excluindo) return;
    setState(() => _salvando = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await Repositorios.admin.atualizarExercicio(widget.exercicio.id, dados);
      _atualizarListas();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Exercício atualizado.')));
      navigator.pop(_ResultadoEdicaoExercicio.salvo);
    } on ApiException catch (erro) {
      _avisar(mensagemDoErro(erro));
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _confirmarExclusao() async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir o exercício?'),
        content: Text(
          'O exercício "${widget.exercicio.nome}" será apagado. '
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
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await Repositorios.admin.excluirExercicio(widget.exercicio.id);
      _atualizarListas();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Exercício excluído.')));
      navigator.pop(_ResultadoEdicaoExercicio.excluido);
    } on ApiException catch (erro) {
      _avisar(
        erro.codigoErro == CodigoErro.registroEmUso
            ? 'Este exercício está em uso em algum treino e não pode ser '
                'excluído.'
            : mensagemDoErro(erro),
      );
      if (mounted) setState(() => _excluindo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.exercicio;
    return NovoExercicioAdminScreen(
      titulo: 'Editar exercício',
      textoBotao: 'Salvar alterações',
      exercicioInicial: NovoExercicioAdminInput(
        nome: e.nome,
        instrucoes: e.instrucoes,
        descricao: e.descricao,
        dificuldade: e.dificuldade,
        tipo: e.tipo,
      ),
      salvando: _salvando,
      excluindo: _excluindo,
      onSalvar: _salvar,
      onExcluir: _confirmarExclusao,
    );
  }
}
