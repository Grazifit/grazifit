import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/paginacao_numerada.dart';
import 'package:grazifit_app/features/exercicios/screens/biblioteca_exercicios_admin_screen.dart';
import 'package:grazifit_app/features/exercicios/state/biblioteca_exercicios_admin_state.dart';
import 'package:grazifit_app/features/treinos/screens/treinos_livres_admin_screen.dart';
import 'package:grazifit_app/features/treinos/screens/treinos_personalizados_admin_screen.dart';
import 'package:grazifit_app/features/treinos/state/treinos_livres_admin_state.dart';
import 'package:grazifit_app/features/treinos/state/treinos_personalizados_admin_state.dart';

String _nome(String prefixo, int n) => '$prefixo ${n.toString().padLeft(2, '0')}';

Future<void> _abrir(WidgetTester tester, Widget tela) async {
  tester.view.physicalSize = const Size(430, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: tela));
  await tester.pumpAndSettle();
}

Finder _pagina(int n) => find.descendant(
      of: find.byType(PaginacaoNumerada),
      matching: find.text('$n'),
    );

void main() {
  group('helpers de paginação', () {
    test('totalDePaginas', () {
      expect(totalDePaginas(0), 1);
      expect(totalDePaginas(10), 1);
      expect(totalDePaginas(11), 2);
      expect(totalDePaginas(25), 3);
    });

    test('itensDaPagina fatia de 10 e ajusta página fora do intervalo', () {
      final itens = List.generate(25, (i) => i + 1);
      expect(itensDaPagina(itens, 1), itens.sublist(0, 10));
      expect(itensDaPagina(itens, 3), itens.sublist(20));
      expect(itensDaPagina(itens, 9), itens.sublist(20));
      expect(itensDaPagina(itens, 0), itens.sublist(0, 10));
      expect(itensDaPagina(<int>[], 1), isEmpty);
    });
  });

  group('treinos livres', () {
    final treinos = [
      for (var i = 1; i <= 25; i++)
        TreinoLivreAdminItem(id: i, nome: _nome('Livre', i), tipo: 'cardio'),
    ];

    testWidgets('mostra 10 por página e troca de página', (tester) async {
      await _abrir(
        tester,
        TreinosLivresAdminScreen(
          estado: EstadoTreinosLivresAdmin.dados,
          treinos: treinos,
          mostrarNavegacaoInferior: false,
        ),
      );

      expect(find.text('Livre 01'), findsOneWidget);
      expect(find.text('Livre 10'), findsOneWidget);
      expect(find.text('Livre 11'), findsNothing);
      expect(_pagina(3), findsOneWidget);

      await tester.tap(_pagina(3));
      await tester.pumpAndSettle();
      expect(find.text('Livre 21'), findsOneWidget);
      expect(find.text('Livre 25'), findsOneWidget);
      expect(find.text('Livre 20'), findsNothing);

      await tester.tap(find.byTooltip('Página anterior'));
      await tester.pumpAndSettle();
      expect(find.text('Livre 11'), findsOneWidget);
      expect(find.text('Livre 21'), findsNothing);
    });

    testWidgets('sem paginação com até 10 itens', (tester) async {
      await _abrir(
        tester,
        TreinosLivresAdminScreen(
          estado: EstadoTreinosLivresAdmin.dados,
          treinos: treinos.sublist(0, 10),
          mostrarNavegacaoInferior: false,
        ),
      );
      expect(find.byType(PaginacaoNumerada), findsNothing);
      expect(find.text('Livre 10'), findsOneWidget);
    });
  });

  group('treinos personalizados', () {
    final treinos = [
      for (var i = 1; i <= 12; i++)
        TreinoPersonalizadoAdminItem(
          id: i,
          nome: _nome('Pers', i),
          tipo: 'cardio',
          alunoNome: 'Aluno',
          professorNome: 'Prof',
        ),
    ];

    testWidgets('mostra 10 por página e troca de página', (tester) async {
      await _abrir(
        tester,
        TreinosPersonalizadosAdminScreen(
          estado: EstadoTreinosPersonalizadosAdmin.dados,
          treinos: treinos,
        ),
      );

      expect(find.text('Pers 10'), findsOneWidget);
      expect(find.text('Pers 11'), findsNothing);

      await tester.tap(_pagina(2));
      await tester.pumpAndSettle();
      expect(find.text('Pers 11'), findsOneWidget);
      expect(find.text('Pers 12'), findsOneWidget);
      expect(find.text('Pers 01'), findsNothing);
    });
  });

  group('exercícios', () {
    final exercicios = [
      for (var i = 1; i <= 25; i++)
        ExercicioBibliotecaAdminItem(
          id: i,
          nome: _nome('Exerc', i),
          // 1-12 iniciante, 13-25 avançado.
          dificuldade: i <= 12 ? 'iniciante' : 'avancado',
        ),
    ];

    Widget tela() => BibliotecaExerciciosAdminScreen(
          estado: EstadoBibliotecaExerciciosAdmin.dados,
          exercicios: exercicios,
        );

    testWidgets('mostra 10 por página e troca de página', (tester) async {
      await _abrir(tester, tela());

      expect(find.text('Exerc 10'), findsOneWidget);
      expect(find.text('Exerc 11'), findsNothing);

      await tester.tap(_pagina(2));
      await tester.pumpAndSettle();
      expect(find.text('Exerc 11'), findsOneWidget);
      expect(find.text('Exerc 20'), findsOneWidget);
      expect(find.text('Exerc 21'), findsNothing);
    });

    testWidgets('busca pagina o resultado e volta à página 1', (tester) async {
      await _abrir(tester, tela());
      await tester.tap(_pagina(3));
      await tester.pumpAndSettle();

      // "Exerc 1" casa 01..? Só 10-19 contêm "1" após "Exerc 1": 10-19 (10
      // itens) → uma página, sem paginação.
      await tester.enterText(find.byType(TextField), 'Exerc 1');
      await tester.pumpAndSettle();
      expect(find.text('Exerc 10'), findsOneWidget);
      expect(find.text('Exerc 19'), findsOneWidget);
      expect(find.byType(PaginacaoNumerada), findsNothing);

      // Busca ampla: 25 resultados, de novo na página 1.
      await tester.enterText(find.byType(TextField), 'Exerc');
      await tester.pumpAndSettle();
      expect(find.text('Exerc 01'), findsOneWidget);
      expect(find.text('Exerc 11'), findsNothing);
    });

    testWidgets('filtro de dificuldade pagina o resultado', (tester) async {
      await _abrir(tester, tela());

      final filtros = find.byType(Wrap).last;
      await tester.tap(
        find.descendant(of: filtros, matching: find.text('Iniciante')),
      );
      await tester.pumpAndSettle();

      // 12 iniciantes: 10 na página 1 e 2 na página 2.
      expect(find.text('Exerc 10'), findsOneWidget);
      expect(find.text('Exerc 11'), findsNothing);
      await tester.tap(_pagina(2));
      await tester.pumpAndSettle();
      expect(find.text('Exerc 11'), findsOneWidget);
      expect(find.text('Exerc 12'), findsOneWidget);
      expect(find.text('Exerc 13'), findsNothing);
      expect(_pagina(3), findsNothing);
    });
  });
}
