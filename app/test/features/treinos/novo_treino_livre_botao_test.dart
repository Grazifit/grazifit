import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/features/exercicios/state/biblioteca_exercicios_admin_state.dart';
import 'package:grazifit_app/features/inicio/data/admin_repository.dart';
import 'package:grazifit_app/features/inicio/screens/paginas_admin.dart';
import 'package:grazifit_app/features/treinos/screens/treinos_livres_admin_screen.dart';
import 'package:grazifit_app/features/treinos/state/treinos_livres_admin_state.dart';

class _AdminFalso implements AdminRepository {
  final treinos = <TreinoLivreAdminItem>[
    const TreinoLivreAdminItem(id: 1, nome: 'Full body', tipo: 'resistencia'),
  ];
  var _proximoId = 2;

  @override
  Future<List<TreinoLivreAdminItem>> buscarTreinosLivres() async =>
      List.of(treinos);

  @override
  Future<List<ExercicioBibliotecaAdminItem>> buscarExercicios() async => const [
    ExercicioBibliotecaAdminItem(
      id: 5,
      nome: 'Supino reto',
      dificuldade: 'intermediario',
    ),
  ];

  @override
  Future<void> criarTreinoLivre({
    required String nome,
    required String tipo,
    required List<ExercicioDoTreinoLivre> exercicios,
  }) async {
    treinos.add(TreinoLivreAdminItem(id: _proximoId++, nome: nome, tipo: tipo));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  void telaGrande(WidgetTester tester) {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('TreinosLivresAdminScreen', () {
    Widget app({
      VoidCallback? onNovoTreino,
      required EstadoTreinosLivresAdmin estado,
    }) => MaterialApp(
      home: TreinosLivresAdminScreen(
        estado: estado,
        mostrarNavegacaoInferior: false,
        onNovoTreino: onNovoTreino,
      ),
    );

    testWidgets('sem onNovoTreino nao mostra o botao', (tester) async {
      telaGrande(tester);
      await tester.pumpWidget(app(estado: EstadoTreinosLivresAdmin.vazio));

      expect(find.text('Novo treino'), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('com onNovoTreino mostra o botao e toca chama o callback', (
      tester,
    ) async {
      telaGrande(tester);
      var toques = 0;
      await tester.pumpWidget(
        app(
          estado: EstadoTreinosLivresAdmin.vazio,
          onNovoTreino: () => toques++,
        ),
      );

      expect(find.text('Novo treino'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
      await tester.tap(find.text('Novo treino'));
      expect(toques, 1);
    });

    testWidgets('o botao aparece tambem nos estados de erro e vazio', (
      tester,
    ) async {
      telaGrande(tester);
      for (final estado in [
        EstadoTreinosLivresAdmin.erro,
        EstadoTreinosLivresAdmin.semConexao,
        EstadoTreinosLivresAdmin.vazio,
      ]) {
        await tester.pumpWidget(app(estado: estado, onNovoTreino: () {}));
        expect(find.text('Novo treino'), findsOneWidget, reason: '$estado');
      }
    });
  });

  group('PaginaTreinosLivresAdmin', () {
    /// O botao "Adicionar exercicio" mostra um spinner enquanto a biblioteca
    /// esta aberta; `pumpAndSettle` nunca assenta com ele animando.
    Future<void> avancar(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    testWidgets(
      'Novo treino abre a montagem e o treino salvo aparece na lista',
      (tester) async {
        telaGrande(tester);
        final admin = _AdminFalso();
        Repositorios.admin = admin;

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: Scaffold(body: PaginaTreinosLivresAdmin()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Full body'), findsOneWidget);
        expect(find.text('Novo treino'), findsOneWidget);

        await tester.tap(find.text('Novo treino'));
        await tester.pumpAndSettle();
        expect(find.text('Montar treino livre'), findsOneWidget);

        await tester.enterText(find.byType(TextFormField).first, 'Cardio leve');
        await tester.tap(find.text('Adicionar exercício'));
        await avancar(tester);
        await tester.tap(find.text('Supino reto'));
        await avancar(tester);

        final campos = find.byType(TextFormField);
        await tester.enterText(campos.at(0), '3');
        await tester.enterText(campos.at(1), '12');
        await tester.enterText(campos.at(2), '10 kg');
        await tester.tap(find.text('Adicionar ao treino'));
        await avancar(tester);

        await tester.tap(find.text('Salvar treino livre'));
        await avancar(tester);

        // Voltou para a lista e ela foi recarregada com o novo treino.
        expect(find.text('Montar treino livre'), findsNothing);
        expect(admin.treinos.map((t) => t.nome), ['Full body', 'Cardio leve']);
        expect(find.text('Cardio leve'), findsOneWidget);
        expect(find.text('Full body'), findsOneWidget);
      },
    );
  });
}
