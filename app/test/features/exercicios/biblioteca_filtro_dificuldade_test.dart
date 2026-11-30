import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/features/exercicios/screens/biblioteca_exercicios_admin_screen.dart';
import 'package:grazifit_app/features/exercicios/state/biblioteca_exercicios_admin_state.dart';

void main() {
  const exercicios = [
    ExercicioBibliotecaAdminItem(
      id: 1,
      nome: 'Flexão de braço',
      dificuldade: 'iniciante',
    ),
    ExercicioBibliotecaAdminItem(
      id: 2,
      nome: 'Supino reto',
      dificuldade: 'intermediario',
    ),
    ExercicioBibliotecaAdminItem(
      id: 3,
      nome: 'Agachamento livre',
      dificuldade: 'intermediario',
    ),
    ExercicioBibliotecaAdminItem(
      id: 4,
      nome: 'Barra fixa',
      dificuldade: 'avancado',
    ),
  ];

  Future<void> abrir(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: BibliotecaExerciciosAdminScreen(
          estado: EstadoBibliotecaExerciciosAdmin.dados,
          exercicios: exercicios,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// O `Wrap` dos filtros de dificuldade: o ultimo (o primeiro e o das abas).
  final filtros = find.byType(Wrap).last;

  /// O chip de filtro. O mesmo texto aparece em cada item da lista (a
  /// dificuldade do exercicio), por isso a busca fica restrita ao `Wrap`.
  Finder chip(String rotulo) =>
      find.descendant(of: filtros, matching: find.text(rotulo));

  void espera(List<String> visiveis) {
    for (final e in exercicios) {
      expect(
        find.text(e.nome),
        visiveis.contains(e.nome) ? findsOneWidget : findsNothing,
        reason: e.nome,
      );
    }
  }

  testWidgets('mostra os tres filtros, com o intermediario no meio', (
    tester,
  ) async {
    await abrir(tester);

    // Ordem dos chips no Wrap (a posicao na tela depende da largura da fonte).
    final rotulos = tester
        .widgetList<Text>(
          find.descendant(of: filtros, matching: find.byType(Text)),
        )
        .map((t) => t.data)
        .toList();
    expect(rotulos, ['Iniciante', 'Intermediário', 'Avançado']);
    // Sem filtro, todos aparecem.
    espera(exercicios.map((e) => e.nome).toList());
  });

  testWidgets('Intermediario filtra e tocar de novo desfaz', (tester) async {
    await abrir(tester);

    await tester.tap(chip('Intermediário'));
    await tester.pumpAndSettle();
    espera(['Supino reto', 'Agachamento livre']);

    await tester.tap(chip('Intermediário'));
    await tester.pumpAndSettle();
    espera(exercicios.map((e) => e.nome).toList());
  });

  testWidgets('os filtros somam as dificuldades escolhidas', (tester) async {
    await abrir(tester);

    await tester.tap(chip('Intermediário'));
    await tester.tap(chip('Avançado'));
    await tester.pumpAndSettle();

    espera(['Supino reto', 'Agachamento livre', 'Barra fixa']);
  });

  testWidgets('o filtro funciona junto com a busca por texto', (tester) async {
    await abrir(tester);

    await tester.tap(chip('Intermediário'));
    await tester.enterText(find.byType(TextField).first, 'supino');
    await tester.pumpAndSettle();

    espera(['Supino reto']);
  });

  testWidgets('sem intermediario no filtro nada some indevidamente', (
    tester,
  ) async {
    await abrir(tester);

    await tester.tap(chip('Iniciante'));
    await tester.pumpAndSettle();

    espera(['Flexão de braço']);
  });
}
