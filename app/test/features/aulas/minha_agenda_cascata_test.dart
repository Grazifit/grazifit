// Cascata dos cards na Minha agenda do professor: a tela usa
// `EntradaCascata` + `ItemCascata` e os cards entram com fade em cascata.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/entrada_cascata.dart';
import 'package:grazifit_app/features/aulas/data/aulas_professor_repository.dart';
import 'package:grazifit_app/features/aulas/screens/minha_agenda_screen.dart';
import 'package:grazifit_app/features/aulas/state/aulas_providers.dart';
import 'package:grazifit_app/features/aulas/widgets/cartao_aula.dart';

import 'repositorio_aulas_professor_falso.dart';

Widget _app(AgendaProfessor agenda) => ProviderScope(
  overrides: [agendaProfessorProvider.overrideWith((ref) async => agenda)],
  child: MaterialApp(
    locale: const Locale('pt', 'BR'),
    supportedLocales: const [Locale('pt', 'BR'), Locale('en', 'US')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: const MinhaAgendaScreen(),
  ),
);

/// Opacidade atual do card [indice] (o `FadeTransition` do `ItemCascata`).
double _opacidadeCard(WidgetTester tester, int indice) {
  final item = find.ancestor(
    of: find.byType(CartaoAula).at(indice),
    matching: find.byType(ItemCascata),
  );
  expect(item, findsOneWidget);
  final fade = tester.widget<FadeTransition>(
    find.descendant(of: item, matching: find.byType(FadeTransition)).first,
  );
  return fade.opacity.value;
}

void main() {
  testWidgets('os cards da agenda entram em cascata ao chegar os dados', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        AgendaProfessor(
          data: '2026-11-29',
          aulas: [
            aulaDeTeste(),
            aulaDeTeste(idAula: 6, horario: '09:00 - 10:00'),
            aulaDeTeste(idAula: 7, horario: '11:00 - 12:00'),
          ],
        ),
      ),
    );
    // Os dados chegam no quadro seguinte; a cascata começa aqui.
    await tester.pump();

    expect(find.byType(CartaoAula), findsNWidgets(3));
    expect(find.byType(EntradaCascata), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(EntradaCascata),
        matching: find.byType(ItemCascata),
      ),
      findsNWidgets(3),
    );

    // No meio: o 1º já começou e o último ainda está mais atrás.
    await tester.pump(const Duration(milliseconds: 100));
    expect(_opacidadeCard(tester, 0), inExclusiveRange(0, 1));
    expect(_opacidadeCard(tester, 2), lessThan(_opacidadeCard(tester, 0)));

    // Ao final (até 700 ms), todos prontos.
    await tester.pump(const Duration(milliseconds: 600));
    for (var i = 0; i < 3; i++) {
      expect(_opacidadeCard(tester, i), 1);
    }
  });
}
