import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/design_system/components/barra_navegacao_admin.dart';
import 'package:grazifit_app/core/routing/admin_shell_screen.dart';
import 'package:grazifit_app/features/aulas/data/aulas_admin_data.dart';
import 'package:grazifit_app/features/exercicios/screens/biblioteca_exercicios_admin_screen.dart';
import 'package:grazifit_app/features/exercicios/state/biblioteca_exercicios_admin_state.dart';
import 'package:grazifit_app/features/inicio/data/admin_repository.dart';
import 'package:grazifit_app/features/inicio/data/inicio_admin_data.dart';
import 'package:grazifit_app/features/inicio/screens/paginas_admin.dart';
import 'package:grazifit_app/features/pessoas/data/usuarios_admin_data.dart';
import 'package:grazifit_app/features/treinos/state/treinos_livres_admin_state.dart';

/// Cor do rodape original da casca do Admin (a mesma do login e das aulas).
const _corDoRodape = Color(0xFF005B50);

class _AdminFalso implements AdminRepository {
  @override
  Future<InicioAdminData> buscarInicio() async => InicioAdminData.vazio;

  @override
  Future<UsuariosAdminData> buscarUsuarios({
    int pagina = 1,
    bool? ativo,
  }) async => UsuariosAdminData.vazio;

  @override
  Future<List<AulaListaAdminData>> buscarAulas(DateTime dia) async => [];

  @override
  Future<List<TreinoLivreAdminItem>> buscarTreinosLivres() async => [];

  @override
  Future<List<ExercicioBibliotecaAdminItem>> buscarExercicios() async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  void telaGrande(WidgetTester tester) {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Finder noRodape(String rotulo) => find.descendant(
    of: find.byType(BarraNavegacaoAdmin),
    matching: find.text(rotulo),
  );

  Color? corDoTexto(WidgetTester tester, String rotulo) =>
      tester.widget<Text>(noRodape(rotulo)).style?.color;

  group('BarraNavegacaoAdmin', () {
    testWidgets('usa a cor e os destinos do rodape original', (tester) async {
      telaGrande(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: BarraNavegacaoAdmin(
              destinoAtual: 3,
              onSelecionar: (_) {},
            ),
          ),
        ),
      );

      final fundo = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(BarraNavegacaoAdmin),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(fundo.color, _corDoRodape);
      for (final rotulo in ['Início', 'Pessoas', 'Aulas', 'Treinos']) {
        expect(noRodape(rotulo), findsOneWidget);
      }
    });

    testWidgets('marca o destino atual em branco e os demais em white70', (
      tester,
    ) async {
      telaGrande(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: BarraNavegacaoAdmin(
              destinoAtual: 1,
              onSelecionar: (_) {},
            ),
          ),
        ),
      );

      expect(corDoTexto(tester, 'Pessoas'), Colors.white);
      expect(corDoTexto(tester, 'Treinos'), Colors.white70);
      expect(corDoTexto(tester, 'Início'), Colors.white70);
    });

    testWidgets('tocar devolve o indice do destino', (tester) async {
      telaGrande(tester);
      final toques = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: BarraNavegacaoAdmin(
              destinoAtual: 0,
              onSelecionar: toques.add,
            ),
          ),
        ),
      );

      await tester.tap(noRodape('Aulas'));
      await tester.tap(noRodape('Treinos'));

      expect(toques, [2, 3]);
    });
  });

  group('BibliotecaExerciciosAdminScreen', () {
    testWidgets('mostra o mesmo rodape da casca, com Treinos marcado', (
      tester,
    ) async {
      telaGrande(tester);
      await tester.pumpWidget(
        const MaterialApp(home: BibliotecaExerciciosAdminScreen()),
      );

      final barra = tester.widget<BarraNavegacaoAdmin>(
        find.byType(BarraNavegacaoAdmin),
      );
      expect(barra.destinoAtual, 3);
      final fundo = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(BarraNavegacaoAdmin),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(fundo.color, _corDoRodape);
    });

    testWidgets('outra aba chama onNavegar; Treinos so volta a lista', (
      tester,
    ) async {
      telaGrande(tester);
      final destinos = <int>[];
      var voltouParaLista = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: BibliotecaExerciciosAdminScreen(
            onNavegar: destinos.add,
            onAbrirTreinosLivres: () => voltouParaLista++,
          ),
        ),
      );

      await tester.tap(noRodape('Pessoas'));
      expect(destinos, [1]);

      await tester.tap(noRodape('Treinos'));
      expect(destinos, [1]);
      expect(voltouParaLista, 1);
    });
  });

  group('PaginaTreinosLivresAdmin', () {
    Future<List<int>> abrirBiblioteca(WidgetTester tester) async {
      Repositorios.admin = _AdminFalso();
      telaGrande(tester);
      final destinos = <int>[];
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: PaginaTreinosLivresAdmin(onNavegar: destinos.add),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exercícios'));
      await tester.pumpAndSettle();
      expect(find.byType(BibliotecaExerciciosAdminScreen), findsOneWidget);
      return destinos;
    }

    testWidgets('sair da biblioteca por outra aba avisa a casca do destino', (
      tester,
    ) async {
      final destinos = await abrirBiblioteca(tester);

      await tester.tap(noRodape('Pessoas'));
      await tester.pumpAndSettle();

      expect(destinos, [1]);
      expect(find.byType(BibliotecaExerciciosAdminScreen), findsNothing);
    });

    testWidgets('tocar em Treinos volta a lista sem trocar de aba', (
      tester,
    ) async {
      final destinos = await abrirBiblioteca(tester);

      await tester.tap(noRodape('Treinos'));
      await tester.pumpAndSettle();

      expect(destinos, isEmpty);
      expect(find.byType(BibliotecaExerciciosAdminScreen), findsNothing);
    });
  });

  group('AdminShellScreen', () {
    int abaDaCasca(WidgetTester tester) => tester
        .widget<BarraNavegacaoAdmin>(find.byType(BarraNavegacaoAdmin))
        .destinoAtual;

    testWidgets('anima a entrada da aba e o deslocamento do indicador', (
      tester,
    ) async {
      Repositorios.admin = _AdminFalso();
      telaGrande(tester);
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: AdminShellScreen())),
      );
      await tester.pumpAndSettle();

      final indicador = find.descendant(
        of: find.byType(BarraNavegacaoAdmin),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.constraints?.maxWidth == 28 &&
              widget.constraints?.maxHeight == 3 &&
              (widget.decoration as BoxDecoration?)?.color == Colors.white,
        ),
      );
      final inicio = tester.getCenter(indicador).dx;
      final destino = tester.getCenter(noRodape('Treinos')).dx;
      await tester.tap(noRodape('Treinos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final posicao = tester.getCenter(indicador).dx;
      expect(posicao, greaterThan(inicio));
      expect(posicao, lessThan(destino));

      final transicao = find.ancestor(
        of: find.byType(PaginaTreinosLivresAdmin),
        matching: find.byType(FadeTransition),
      );
      expect(
        tester
            .widgetList<FadeTransition>(transicao)
            .any(
              (widget) => widget.opacity.value > 0 && widget.opacity.value < 1,
            ),
        isTrue,
      );

      await tester.pumpAndSettle();
      expect(tester.getCenter(indicador).dx, closeTo(destino, 0.01));
      expect(abaDaCasca(tester), 3);
    });

    testWidgets(
      'da biblioteca, tocar em Pessoas leva direto para Pessoas (nao para Treinos)',
      (tester) async {
        Repositorios.admin = _AdminFalso();
        telaGrande(tester);
        await tester.pumpWidget(
          const ProviderScope(child: MaterialApp(home: AdminShellScreen())),
        );
        await tester.pumpAndSettle();

        // Casca -> Treinos -> Exercicios.
        await tester.tap(noRodape('Treinos'));
        await tester.pumpAndSettle();
        expect(abaDaCasca(tester), 3);
        await tester.tap(find.text('Exercícios'));
        await tester.pumpAndSettle();
        expect(find.byType(BibliotecaExerciciosAdminScreen), findsOneWidget);
        // Os botoes flutuantes da casca (Pessoas e Novo treino) tem tags
        // diferentes: tag repetida quebra a animacao de rota em debug.
        expect(tester.takeException(), isNull);

        await tester.tap(noRodape('Pessoas'));
        await tester.pumpAndSettle();

        expect(find.byType(BibliotecaExerciciosAdminScreen), findsNothing);
        expect(abaDaCasca(tester), 1);
        expect(corDoTexto(tester, 'Pessoas'), Colors.white);
      },
    );

    testWidgets('da biblioteca, cada aba do rodape leva para a sua pagina', (
      tester,
    ) async {
      Repositorios.admin = _AdminFalso();
      telaGrande(tester);
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: AdminShellScreen())),
      );
      await tester.pumpAndSettle();

      for (final (rotulo, aba) in [('Início', 0), ('Aulas', 2)]) {
        await tester.tap(noRodape('Treinos'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Exercícios'));
        await tester.pumpAndSettle();

        await tester.tap(noRodape(rotulo));
        await tester.pumpAndSettle();

        expect(abaDaCasca(tester), aba, reason: rotulo);
      }
    });

    testWidgets(
      'da biblioteca, tocar em Treinos volta para a lista de treinos',
      (tester) async {
        Repositorios.admin = _AdminFalso();
        telaGrande(tester);
        await tester.pumpWidget(
          const ProviderScope(child: MaterialApp(home: AdminShellScreen())),
        );
        await tester.pumpAndSettle();
        await tester.tap(noRodape('Treinos'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Exercícios'));
        await tester.pumpAndSettle();

        await tester.tap(noRodape('Treinos'));
        await tester.pumpAndSettle();

        expect(find.byType(BibliotecaExerciciosAdminScreen), findsNothing);
        expect(abaDaCasca(tester), 3);
      },
    );
  });
}
