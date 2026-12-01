import 'package:flutter/material.dart';
import 'package:shared/dtos/aula_rotulos.dart';
import 'package:shared/dtos/aula_serializer.dart'
    show categoriasAula, dataParaJson;

import '../data/agenda_repository.dart';
import '../data/aula.dart';
import '../widgets/esqueleto_agenda_aluno.dart';
import '../widgets/icone_modalidade.dart';
import 'tela_detalhe_aula.dart';
import 'tela_meus_agendamentos_aluno.dart';
import '../../treinos/screens/tela_treino_aluno.dart';
import '../../avaliacoes/screens/tela_evolucao_aluno.dart';
import '../../pessoas/screens/tela_perfil_aluno.dart';
import '../../../core/data/repositorios.dart';
import '../../../core/design_system/components/botao_sair.dart';
import '../../../core/design_system/components/entrada_cascata.dart';
import '../../../core/design_system/components/escala_toque.dart';
import '../../../core/design_system/components/texto_data_cabecalho.dart';
import '../../../core/utils/datas.dart';
import '../../../core/theme/app_colors.dart';

/// Tela de agenda do aluno: abas (Agenda / Meus agendamentos), seletor de dia,
/// chips de categoria e lista de aulas do dia.
///
/// Os dados vêm de um [AgendaRepository]. Se nenhum for informado, usa o
/// definido em `core/data/repositorios.dart`.
class TelaAgendaAluno extends StatefulWidget {
  final AgendaRepository? repository;

  /// Relógio da tela (dia de hoje). Padrão: o relógio do aparelho.
  final DateTime Function()? agora;

  final bool mostrarNavegacaoInferior;

  const TelaAgendaAluno({
    super.key,
    this.repository,
    this.agora,
    this.mostrarNavegacaoInferior = true,
  });

  @override
  State<TelaAgendaAluno> createState() => _TelaAgendaAlunoState();
}

class _TelaAgendaAlunoState extends State<TelaAgendaAluno> {
  static const Color kGreen = AppColors.verde;
  static const Color kBackground = AppColors.fundo;

  // Cores e fonte do manual de marca, só no seletor de dia (como na aula avulsa).
  static const _brandPrimary = Color(0xFF02594F);
  static const _branco = Color(0xFFFFFFFF);
  static const _n800 = Color(0xFF28312F);
  static const _n300 = Color(0xFFC0CBC8);
  static const _n500 = Color(0xFF6C7977);
  static const _fonte = 'Barlow';
  // Hover/foco/toque em verde da marca (em vez do roxo padrão do Material).
  static final _overlayMarca = WidgetStateProperty.resolveWith<Color?>(
    (estados) =>
        estados.contains(WidgetState.hovered) ||
            estados.contains(WidgetState.focused) ||
            estados.contains(WidgetState.pressed)
        ? const Color(0x1F02594F)
        : Colors.transparent,
  );

  int _abaSelecionada = 0; // 0 = Agenda, 1 = Meus agendamentos
  int _navSelecionado = 0;
  String? _categoria; // código; null = todas

  late DateTime _dia;
  late final AgendaRepository _repo;
  late Future<List<Aula>> _future;

  DateTime _agora() => widget.agora?.call() ?? DateTime.now();

  DateTime get _hoje {
    final agora = _agora();
    return DateTime(agora.year, agora.month, agora.day);
  }

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? Repositorios.agenda;
    _dia = _hoje;
    _future = _carregar();
  }

  Future<List<Aula>> _carregar() =>
      _repo.buscarAulas(data: _dia, categoria: _categoria);

  void _recarregar() {
    setState(() {
      _future = _carregar();
    });
  }

  void _trocarDia(DateTime dia) {
    setState(() {
      _dia = dia;
      _future = _carregar();
    });
  }

  void _selecionarCategoria(String? codigo) {
    setState(() {
      _categoria = codigo;
      _future = _carregar();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                const _CabecalhoAgenda(),
                _buildAbas(),
                Expanded(child: _buildCorpo()),
              ],
            ),
          ),
          const Positioned(
            top: 0,
            right: 4,
            child: SafeArea(child: BotaoSair()),
          ),
        ],
      ),
      bottomNavigationBar: widget.mostrarNavegacaoInferior
          ? _buildNavInferior()
          : null,
    );
  }

  Widget _buildErro() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40, color: Colors.black45),
            const SizedBox(height: 12),
            const Text(
              'Não foi possível carregar a agenda.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.black87),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _recarregar,
              style: OutlinedButton.styleFrom(
                foregroundColor: kGreen,
                side: const BorderSide(color: kGreen),
              ),
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCorpo() {
    return Column(
      children: [
        _buildSeletorDia(),
        _buildFiltros(),
        Expanded(
          child: FutureBuilder<List<Aula>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                // Skeleton com a mesma lista de cards.
                return EsqueletoAgendaAluno(construir: _listaCartoes);
              }
              if (snapshot.hasError || snapshot.data == null) {
                return _buildErro();
              }
              return _buildLista(snapshot.data!);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLista(List<Aula> aulas) {
    if (aulas.isEmpty) {
      return const Center(
        child: Text(
          'Nenhuma aula disponível.',
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
      );
    }
    // Cascata a cada lista nova (troca de dia ou de categoria passa pelo
    // carregando e remonta o grupo; a chave cobre o resto).
    return EntradaCascata(
      chave: aulas,
      child: _listaCartoes(aulas, aoTocar: _abrirDetalhe),
    );
  }

  /// Lista de cards. Sem [aoTocar] (skeleton), os cards não reagem ao toque.
  Widget _listaCartoes(List<Aula> aulas, {ValueChanged<Aula>? aoTocar}) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      itemCount: aulas.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final aula = aulas[index];
        return ItemCascata(
          indice: index,
          child: CartaoClicavelAluno(
            onTap: aoTocar == null ? null : () => aoTocar(aula),
            child: _buildCardAula(aula),
          ),
        );
      },
    );
  }

  Future<void> _abrirDetalhe(Aula aula) async {
    final agendou = await Navigator.of(
      context,
      rootNavigator: !widget.mostrarNavegacaoInferior,
    ).push<bool>(
      MaterialPageRoute(
        builder: (_) => TelaDetalheAula(aula: aula, repository: _repo),
      ),
    );
    if (agendou == true) _recarregar();
  }

  Future<void> _selecionarAba(int index) async {
    if (index == 1) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TelaMeusAgendamentosAluno(
            repository: _repo,
            agora: widget.agora,
            mostrarNavegacaoInferior: widget.mostrarNavegacaoInferior,
          ),
        ),
      );
      return;
    }
    setState(() => _abaSelecionada = index);
  }

  void _selecionarNav(int index) {
    if (index == 1) {
      // Treinos: abre a tela por cima; a Agenda continua marcada ao voltar.
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const TelaTreinosAluno()),
      );
      return;
    }
    if (index == 2) {
      // Evolução: abre a tela por cima; a Agenda continua marcada ao voltar.
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const TelaEvolucaoAluno()),
      );
      return;
    }
    if (index == 3) {
      // Perfil: abre a tela por cima; a Agenda continua marcada ao voltar.
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const TelaPerfilAluno()),
      );
      return;
    }
    setState(() => _navSelecionado = index);
  }

  Widget _buildAbas() {
    return Container(
      color: kBackground,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Expanded(child: _buildAba('Agenda', 0)),
          const SizedBox(width: 10),
          Expanded(child: _buildAba('Meus agendamentos', 1)),
        ],
      ),
    );
  }

  Widget _buildAba(String texto, int index) {
    final selecionada = _abaSelecionada == index;
    return GestureDetector(
      onTap: () => _selecionarAba(index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selecionada ? kGreen : Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          texto,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selecionada ? Colors.white : Colors.black87,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  /// Dia exibido por extenso; toque para escolher outro.
  Widget _buildSeletorDia() {
    final hoje = _hoje;
    final podeVoltar = _dia.isAfter(hoje);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Dia anterior',
            onPressed: podeVoltar
                ? () => _trocarDia(DateTime(_dia.year, _dia.month, _dia.day - 1))
                : null,
            icon: const Icon(Icons.chevron_left, color: kGreen),
          ),
          Expanded(
            child: TextButton(
              onPressed: _escolherDia,
              style: TextButton.styleFrom(
                foregroundColor: _brandPrimary,
              ).copyWith(overlayColor: _overlayMarca),
              child: TextoDataCabecalho(
                _textoDia(_dia),
                centralizar: true,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Próximo dia',
            onPressed: () =>
                _trocarDia(DateTime(_dia.year, _dia.month, _dia.day + 1)),
            icon: const Icon(Icons.chevron_right, color: kGreen),
          ),
        ],
      ),
    );
  }

  String _textoDia(DateTime dia) =>
      Datas.porExtenso(dataParaJson(dia)) ?? dataParaJson(dia);

  Future<void> _escolherDia() async {
    final hoje = _hoje;
    final escolhido = await showDatePicker(
      context: context,
      initialDate: _dia,
      firstDate: hoje,
      lastDate: DateTime(hoje.year + 2, hoje.month, hoje.day),
      builder: _temaCalendario,
    );
    if (escolhido == null || !mounted) return;
    _trocarDia(DateTime(escolhido.year, escolhido.month, escolhido.day));
  }

  /// Tema local do seletor de dia: cores e Barlow da marca, sem mudar o tema global.
  Widget _temaCalendario(BuildContext context, Widget? child) {
    final tema = Theme.of(context);
    WidgetStateColor selecionado(Color sim, Color nao) =>
        WidgetStateColor.resolveWith(
          (estados) => estados.contains(WidgetState.selected) ? sim : nao,
        );
    final botao = TextButton.styleFrom(
      foregroundColor: _brandPrimary,
      textStyle: const TextStyle(
        fontFamily: _fonte,
        fontWeight: FontWeight.w600,
      ),
    );
    return Theme(
      data: tema.copyWith(
        colorScheme: tema.colorScheme.copyWith(
          primary: _brandPrimary,
          onPrimary: _branco,
          secondary: _brandPrimary,
          onSecondary: _branco,
          surface: _branco,
          onSurface: _n800,
          onSurfaceVariant: _n500,
          outline: _n300,
          outlineVariant: _n300,
          surfaceTint: _branco,
          surfaceContainerHigh: _branco,
          surfaceContainerHighest: _branco,
        ),
        textTheme: tema.textTheme.apply(
          fontFamily: _fonte,
          bodyColor: _n800,
          displayColor: _n800,
        ),
        primaryTextTheme: tema.primaryTextTheme.apply(fontFamily: _fonte),
        textButtonTheme: TextButtonThemeData(style: botao),
        datePickerTheme: DatePickerThemeData(
          backgroundColor: _branco,
          surfaceTintColor: _branco,
          headerBackgroundColor: _brandPrimary,
          headerForegroundColor: _branco,
          dividerColor: _n300,
          weekdayStyle: const TextStyle(fontFamily: _fonte, color: _n500),
          dayForegroundColor: selecionado(_branco, _n800),
          dayBackgroundColor: selecionado(_brandPrimary, Colors.transparent),
          todayForegroundColor: selecionado(_branco, _brandPrimary),
          todayBackgroundColor: selecionado(_brandPrimary, Colors.transparent),
          todayBorder: const BorderSide(color: _brandPrimary, width: 1.5),
          cancelButtonStyle: botao,
          confirmButtonStyle: botao,
        ),
      ),
      child: child ?? const SizedBox.shrink(),
    );
  }

  /// Chips de categoria: toque no ativo limpa o filtro.
  Widget _buildFiltros() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        itemCount: categoriasAula.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final codigo = categoriasAula.elementAt(index);
          final selecionada = _categoria == codigo;
          return GestureDetector(
            onTap: () => _selecionarCategoria(selecionada ? null : codigo),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: selecionada ? kGreen : Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    iconeDaModalidade(codigo),
                    size: 16,
                    color: selecionada ? Colors.white : Colors.black54,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    rotuloCategoriaAula(codigo),
                    style: TextStyle(
                      color: selecionada ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCardAula(Aula aula) {
    final cancelada = aula.status == StatusAula.cancelada;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${aula.horarioInicio} – ${aula.horarioFim}',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: cancelada ? Colors.black45 : Colors.black87,
                  decoration:
                      cancelada ? TextDecoration.lineThrough : null,
                ),
              ),
              _buildBadgeStatus(aula.status),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                iconeDaModalidade(aula.categoria),
                size: 14,
                color: Colors.black54,
              ),
              const SizedBox(width: 6),
              Text(
                aula.rotuloCategoria,
                style: const TextStyle(fontSize: 13, color: Colors.black87),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDEDED),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  aula.rotuloTipo,
                  style: const TextStyle(fontSize: 11.5, color: Colors.black54),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (aula.professor?.isNotEmpty ?? false) ...[
            Text(
              aula.professor!,
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            '${aula.vagasOcupadas} de ${aula.vagasTotais} vagas',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadgeStatus(StatusAula status) {
    switch (status) {
      case StatusAula.disponivel:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.verdeClaro,
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Text(
            'Disponível',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: kGreen,
            ),
          ),
        );
      case StatusAula.lotada:
        return const Text(
          'Lotada',
          style: TextStyle(fontSize: 12.5, color: Colors.black45),
        );
      case StatusAula.cancelada:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF9E3E1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Text(
            'Cancelada',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.vermelho,
            ),
          ),
        );
    }
  }

  Widget _buildNavInferior() {
    final itens = [
      (Icons.calendar_today, 'Agenda'),
      (Icons.fitness_center, 'Treinos'),
      (Icons.trending_up, 'Evolução'),
      (Icons.person, 'Perfil'),
    ];
    return Container(
      color: kGreen,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(itens.length, (index) {
            final selecionado = _navSelecionado == index;
            final item = itens[index];
            return GestureDetector(
              onTap: () => _selecionarNav(index),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    item.$1,
                    size: 22,
                    color: selecionado ? Colors.white : Colors.white54,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.$2,
                    style: TextStyle(
                      fontSize: 11,
                      color: selecionado ? Colors.white : Colors.white54,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// Cabeçalho da tela: título "Agenda" à esquerda e o logo
/// colorido (pinwheel de 4 pétalas) centralizado.
class _CabecalhoAgenda extends StatelessWidget {
  const _CabecalhoAgenda();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.fundo,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Agenda',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
          Image.asset(
            'lib/features/agendamentos/widgets/logo.png',
            width: 32,
            height: 32,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }
}

/// Card clicável sem InkWell (sem ripple): encolhe ao pressionar.
/// Sem [onTap], não anima.
class CartaoClicavelAluno extends StatelessWidget {
  const CartaoClicavelAluno({super.key, required this.onTap, required this.child});

  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return EscalaToque(
      ativo: onTap != null,
      builder: (context, aoPressionar) => GestureDetector(
        onTap: onTap,
        onTapDown: aoPressionar == null ? null : (_) => aoPressionar(true),
        onTapUp: aoPressionar == null ? null : (_) => aoPressionar(false),
        onTapCancel: aoPressionar == null ? null : () => aoPressionar(false),
        child: child,
      ),
    );
  }
}
