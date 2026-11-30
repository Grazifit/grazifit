import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/paginacao_numerada.dart';
import 'package:grazifit_app/features/treinos/screens/treinos_livres_admin_screen.dart';
import 'package:grazifit_app/features/treinos/screens/treinos_personalizados_admin_screen.dart';
import 'package:grazifit_app/features/treinos/state/treinos_livres_admin_state.dart';
import 'package:grazifit_app/features/treinos/state/treinos_personalizados_admin_state.dart';

Future<void> _abrir(WidgetTester tester, Widget tela) async {
  tester.view.physicalSize = const Size(430, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: tela));
  await tester.pumpAndSettle();
}

/// O `Wrap` dos filtros por tipo (o primeiro é o das abas).
Finder _chip(String rotulo) => find.descendant(
      of: find.byType(Wrap).last,
      matching: find.text(rotulo),
    );

Future<void> _toca(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Finder _pagina(int n) => find.descendant(
      of: find.byType(PaginacaoNumerada),
      matching: find.text('$n'),
    );

void main() {
  group('treinos livres', () {
    final treinos = [
      const TreinoLivreAdminItem(id: 1, nome: 'Corrida leve', tipo: 'cardio'),
      const TreinoLivreAdminItem(id: 2, nome: 'Circuito de fôlego', tipo: 'resistencia'),
      const TreinoLivreAdminItem(id: 3, nome: 'Alongamento total', tipo: 'mobilidade'),
      const TreinoLivreAdminItem(id: 4, nome: 'Peito e tríceps', tipo: 'hipertrofia'),
      const TreinoLivreAdminItem(id: 5, nome: 'Carga máxima', tipo: 'forca'),
    ];

    Widget tela(List<TreinoLivreAdminItem> itens) => TreinosLivresAdminScreen(
          estado: EstadoTreinosLivresAdmin.dados,
          treinos: itens,
          mostrarNavegacaoInferior: false,
        );

    testWidgets('oferece os cinco tipos e mostra tudo sem filtro', (tester) async {
      await _abrir(tester, tela(treinos));
      for (final r in ['Força', 'Hipertrofia', 'Resistência', 'Cardio', 'Mobilidade']) {
        expect(_chip(r), findsOneWidget, reason: r);
      }
      for (final t in treinos) {
        expect(find.text(t.nome), findsOneWidget, reason: t.nome);
      }
    });

    testWidgets('filtra por um tipo e combina dois', (tester) async {
      await _abrir(tester, tela(treinos));

      await _toca(tester, _chip('Cardio'));
      expect(find.text('Corrida leve'), findsOneWidget);
      expect(find.text('Circuito de fôlego'), findsNothing);

      await _toca(tester, _chip('Mobilidade'));
      expect(find.text('Corrida leve'), findsOneWidget);
      expect(find.text('Alongamento total'), findsOneWidget);
      expect(find.text('Carga máxima'), findsNothing);

      // Desmarcar tudo volta a mostrar todos.
      await _toca(tester, _chip('Cardio'));
      await _toca(tester, _chip('Mobilidade'));
      expect(find.text('Carga máxima'), findsOneWidget);
    });

    testWidgets('busca por nome e combina com o tipo', (tester) async {
      await _abrir(tester, tela(treinos));

      await tester.enterText(find.byType(TextField), 'c');
      await tester.pumpAndSettle();
      // "c" aparece em Corrida, Circuito, Peito e tríceps e Carga; não em
      // Alongamento total.
      expect(find.text('Alongamento total'), findsNothing);
      expect(find.text('Corrida leve'), findsOneWidget);

      await _toca(tester, _chip('Cardio'));
      expect(find.text('Corrida leve'), findsOneWidget);
      expect(find.text('Circuito de fôlego'), findsNothing);
    });

    testWidgets('mensagem quando nada corresponde', (tester) async {
      await _abrir(tester, tela(treinos));
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(
        find.text('Nenhum treino encontrado para os filtros selecionados.'),
        findsOneWidget,
      );
    });

    testWidgets('o filtro pagina o resultado e volta à página 1', (tester) async {
      final muitos = [
        for (var i = 1; i <= 25; i++)
          TreinoLivreAdminItem(
            id: i,
            nome: 'Treino ${i.toString().padLeft(2, '0')}',
            // 1-12 cardio, 13-25 mobilidade.
            tipo: i <= 12 ? 'cardio' : 'mobilidade',
          ),
      ];
      await _abrir(tester, tela(muitos));

      await _toca(tester, _pagina(3));
      expect(find.text('Treino 25'), findsOneWidget);

      await _toca(tester, _chip('Cardio'));
      // 12 de cardio: página 1 com 10; a paginação cai para 2 páginas.
      expect(find.text('Treino 01'), findsOneWidget);
      expect(find.text('Treino 10'), findsOneWidget);
      expect(find.text('Treino 11'), findsNothing);
      expect(_pagina(3), findsNothing);

      await _toca(tester, _pagina(2));
      expect(find.text('Treino 11'), findsOneWidget);
      expect(find.text('Treino 12'), findsOneWidget);
    });

    testWidgets('lista vazia não mostra busca nem filtros', (tester) async {
      await _abrir(tester, tela(const []));
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Nenhum treino livre disponível no momento.'), findsOneWidget);
    });
  });

  group('treinos personalizados', () {
    final treinos = [
      const TreinoPersonalizadoAdminItem(
        id: 1,
        nome: 'Pernas da Camila',
        tipo: 'resistencia',
        alunoNome: 'Camila',
        professorNome: 'Ana',
      ),
      const TreinoPersonalizadoAdminItem(
        id: 2,
        nome: 'Corrida do Diego',
        tipo: 'cardio',
        alunoNome: 'Diego',
        professorNome: 'Bruno',
      ),
      const TreinoPersonalizadoAdminItem(
        id: 3,
        nome: 'Costas da Fernanda',
        tipo: 'hipertrofia',
        alunoNome: 'Fernanda',
        professorNome: 'Carla',
      ),
    ];

    Widget tela() => TreinosPersonalizadosAdminScreen(
          estado: EstadoTreinosPersonalizadosAdmin.dados,
          treinos: treinos,
        );

    testWidgets('filtra por tipo', (tester) async {
      await _abrir(tester, tela());
      await _toca(tester, _chip('Resistência'));
      expect(find.text('Pernas da Camila'), findsOneWidget);
      expect(find.text('Corrida do Diego'), findsNothing);
      expect(find.text('Costas da Fernanda'), findsNothing);

      await _toca(tester, _chip('Hipertrofia'));
      expect(find.text('Costas da Fernanda'), findsOneWidget);
    });

    testWidgets('busca por nome do treino', (tester) async {
      await _abrir(tester, tela());
      await tester.enterText(find.byType(TextField), 'cor');
      await tester.pumpAndSettle();
      expect(find.text('Corrida do Diego'), findsOneWidget);
      expect(find.text('Pernas da Camila'), findsNothing);

      await tester.tap(find.byTooltip('Limpar busca'));
      await tester.pumpAndSettle();
      expect(find.text('Pernas da Camila'), findsOneWidget);
    });
  });
}
