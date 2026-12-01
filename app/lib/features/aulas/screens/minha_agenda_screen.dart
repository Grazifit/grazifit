// app/lib/features/aulas/screens/minha_agenda_screen.dart
//
// Minha agenda (professor): aulas do dia, com selo de "Últimas vagas" e
// "Cancelada". Tocar em uma aula abre o Detalhe da aula. Dados de
// `agendaProfessorProvider`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/dtos/aula_serializer.dart' show dataParaJson;

import '../../../core/design_system/components/barra_navegacao.dart';
import '../../../core/design_system/components/entrada_cascata.dart';
import '../../../core/design_system/components/linha_marca_cabecalho.dart';
import '../../../core/design_system/components/texto_data_cabecalho.dart';
import '../../../core/state/estado_async.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/datas.dart';
import '../data/aulas_professor_repository.dart';
import '../state/aulas_providers.dart';
import '../widgets/cartao_aula.dart';
import '../widgets/esqueleto_minha_agenda.dart';
import 'detalhe_aula_screen.dart';

// Cores e fonte do manual de marca, só no seletor de dia (como na agenda do aluno).
const _brandPrimary = Color(0xFF02594F);
const _branco = Color(0xFFFFFFFF);
const _n800 = Color(0xFF28312F);
const _n300 = Color(0xFFC0CBC8);
const _n500 = Color(0xFF6C7977);
const _fonte = 'Barlow';

class MinhaAgendaScreen extends ConsumerWidget {
  /// Relógio da tela (dia de hoje). Padrão: o relógio do aparelho.
  final DateTime Function()? agora;

  final bool mostrarNavegacaoInferior;

  const MinhaAgendaScreen({
    super.key,
    this.agora,
    this.mostrarNavegacaoInferior = true,
  });

  DateTime _hoje() {
    final a = agora?.call() ?? DateTime.now();
    return DateTime(a.year, a.month, a.day);
  }

  void _irPara(WidgetRef ref, DateTime dia) {
    ref.read(diaAgendaProfessorProvider.notifier).state = dataParaJson(dia);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agenda = ref.watch(agendaProfessorProvider);
    final escolhido = ref.watch(diaAgendaProfessorProvider);
    final hoje = _hoje();
    final dia = escolhido == null ? hoje : DateTime.parse(escolhido);
    // Durante a troca de dia, o cabeçalho já mostra o dia novo.
    final dataExibida = agenda.isLoading || agenda.value == null
        ? dataParaJson(dia)
        : agenda.value!.data;

    return Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CabecalhoMinhaAgenda(),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Dia anterior',
                      onPressed: dia.isAfter(hoje)
                          ? () => _irPara(
                              ref,
                              DateTime(dia.year, dia.month, dia.day - 1),
                            )
                          : null,
                      icon: const Icon(Icons.chevron_left, color: AppColors.verde),
                    ),
                    Expanded(
                      child: TextButton(
                        onPressed: () => _escolherDia(context, ref, hoje, dia),
                        style: TextButton.styleFrom(
                          foregroundColor: _brandPrimary,
                        ),
                        child: TextoDataCabecalho(
                          Datas.porExtenso(dataExibida) ?? dataExibida,
                          centralizar: true,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Próximo dia',
                      onPressed: () => _irPara(
                        ref,
                        DateTime(dia.year, dia.month, dia.day + 1),
                      ),
                      icon: const Icon(Icons.chevron_right, color: AppColors.verde),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: EstadoAsync<AgendaProfessor>(
                  valor: agenda,
                  aoTentarNovamente: () =>
                      ref.invalidate(agendaProfessorProvider),
                  vazio: (a) => a.aulas.isEmpty,
                  textoVazio: 'Nenhuma aula hoje.',
                  // Cards fictícios com a mesma altura.
                  esqueleto: const EsqueletoMinhaAgenda(),
                  // Cascata ao abrir e a cada dia novo.
                  dados: (a) => EntradaCascata(
                    chave: a.data,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      children: [
                        for (final (i, aula) in a.aulas.indexed)
                          ItemCascata(
                            indice: i,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: CartaoAula(
                                horario: aula.horario,
                                modalidade: aula.modalidade,
                                tipo: aula.tipo,
                                professor: aula.professor,
                                vagasOcupadas: aula.vagasOcupadas,
                                vagasTotais: aula.vagasTotais,
                                status: aula.status,
                                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DetalheAulaScreen(idAula: aula.idAula))),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: mostrarNavegacaoInferior
            ? const BarraNavegacao(indiceAtual: 0)
            : null,
      );
  }

  /// Seletor de dia: de hoje até dois anos à frente, como na agenda do aluno.
  Future<void> _escolherDia(
    BuildContext context,
    WidgetRef ref,
    DateTime hoje,
    DateTime dia,
  ) async {
    final escolhido = await showDatePicker(
      context: context,
      initialDate: dia,
      firstDate: hoje,
      lastDate: DateTime(hoje.year + 2, hoje.month, hoje.day),
      builder: _temaCalendario,
    );
    if (escolhido == null || !context.mounted) return;
    _irPara(ref, DateTime(escolhido.year, escolhido.month, escolhido.day));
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
}

/// Cabeçalho da Minha agenda: símbolo da marca centralizado numa linha
/// própria, com o Sair à direita, e o título em tamanho normal logo abaixo.
class _CabecalhoMinhaAgenda extends StatelessWidget {
  const _CabecalhoMinhaAgenda();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LinhaMarcaCabecalho(),
          Padding(
            padding: EdgeInsets.only(left: 16),
            child: Text(
              'Minha agenda',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
