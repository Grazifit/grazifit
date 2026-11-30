import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/features/agendamentos/data/agenda_repository.dart';
import 'package:grazifit_app/features/agendamentos/data/agendamento.dart';
import 'package:grazifit_app/features/agendamentos/data/aula.dart';
import 'package:grazifit_app/features/agendamentos/screens/tela_meus_agendamentos_aluno.dart';

final _agora = DateTime(2026, 11, 29, 10, 0);

Agendamento _agendamento(int id, String categoria) => Agendamento(
  id: id,
  idAula: id + 100,
  status: 'agendado',
  dataAula: '2026-12-02',
  horarioInicio: '07:00',
  horarioFim: '08:00',
  categoria: categoria,
  tipo: 'coletiva',
  professor: 'Carla Dias',
  vagasMaxima: 8,
);

class _RepositorioFalso implements AgendaRepository {
  _RepositorioFalso(this.proximos);

  final List<Agendamento> proximos;

  @override
  Future<List<Aula>> buscarAulas({
    required DateTime data,
    String? categoria,
  }) async => const [];

  @override
  Future<void> agendarAula(int idAula) async {}

  @override
  Future<List<Agendamento>> buscarMeusAgendamentos({
    required PeriodoAgendamento periodo,
  }) async => periodo == PeriodoAgendamento.futuro ? proximos : const [];

  @override
  Future<void> cancelarAgendamento(int idAgendamento) async {}
}

Future<void> _abrirCom(WidgetTester tester, List<Agendamento> itens) async {
  tester.view.physicalSize = const Size(430, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR'), Locale('en', 'US')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: TelaMeusAgendamentosAluno(
          repository: _RepositorioFalso(itens),
          agora: () => _agora,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('item de Meus agendamentos mostra o ícone da sua categoria', (
    tester,
  ) async {
    await _abrirCom(tester, [_agendamento(1, 'crossfit')]);

    expect(find.byIcon(Icons.sports_martial_arts), findsOneWidget);
    expect(find.byIcon(Icons.sports_gymnastics), findsNothing);
  });

  testWidgets('itens de categorias diferentes mostram ícones diferentes', (
    tester,
  ) async {
    await _abrirCom(tester, [
      _agendamento(1, 'pilates'),
      _agendamento(2, 'spinning'),
    ]);

    expect(find.byIcon(Icons.self_improvement), findsOneWidget);
    expect(find.byIcon(Icons.directions_bike), findsOneWidget);
  });
}
