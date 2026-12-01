// Treinos do aluno: skeleton específico, estabilidade do
// layout, cascata e escala de toque nas linhas e no card do
// histórico.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/entrada_cascata.dart';
import 'package:grazifit_app/core/design_system/components/escala_toque.dart';
import 'package:grazifit_app/core/design_system/tokens/movimento.dart';
import 'package:grazifit_app/features/treinos/data/treino_detalhe.dart';
import 'package:grazifit_app/features/treinos/data/treino_resumo.dart';
import 'package:grazifit_app/features/treinos/data/treinos_professor_repository.dart';
import 'package:grazifit_app/features/treinos/data/treinos_repository.dart';
import 'package:grazifit_app/features/treinos/screens/tela_treino_aluno.dart';
import 'package:grazifit_app/features/treinos/widgets/esqueleto_treino_aluno.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../helpers/animacoes.dart';

const _dados = TreinosDoAluno(
  professor: 'Carla Souza',
  treinosDoProfessor: [
    TreinoResumo(id: '1', nome: 'Treino A', objetivo: 'Força'),
    TreinoResumo(id: '2', nome: 'Treino B', objetivo: 'Hipertrofia'),
    TreinoResumo(id: '3', nome: 'Treino C', objetivo: 'Força'),
  ],
  treinosLivres: [
    TreinoResumo(id: '4', nome: 'Livre 1', objetivo: 'Cardio'),
    TreinoResumo(id: '5', nome: 'Livre 2', objetivo: 'Mobilidade'),
  ],
);

class _RepoControlado implements TreinosRepository {
  final resposta = Completer<TreinosDoAluno>();

  @override
  Future<TreinosDoAluno> buscarTreinos() => resposta.future;

  @override
  Future<TreinoDetalhe> buscarTreino(String id) =>
      Completer<TreinoDetalhe>().future;

  @override
  Future<void> confirmarExecucao(String treinoId) async {}

  @override
  Future<HistoricoAluno> buscarHistorico() =>
      Completer<HistoricoAluno>().future;
}

void _telaGrande(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

List<Rect> _retangulos(Finder finder) => [
  for (final e in finder.evaluate())
    (e.renderObject! as RenderBox).localToGlobal(Offset.zero) &
        (e.renderObject! as RenderBox).size,
];

void main() {
  testWidgets(
    'carregando mostra o skeleton dos treinos, sem círculo nem dado real',
    (tester) async {
      _telaGrande(tester);
      await tester.pumpWidget(
        appDeTeste(
          TelaTreinosAluno(repository: _RepoControlado()),
          semAnimacoes: true,
        ),
      );
      await tester.pump();

      expect(find.byType(EsqueletoTreinoAluno), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is Skeletonizer), findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.bySemanticsLabel('Carregando...'), findsOneWidget);
      expect(find.text('Nome do treino'), findsNWidgets(5));
      expect(find.text('Treino A'), findsNothing);
    },
  );

  testWidgets('ao chegar os dados, nenhum card desloca mais de 8 px', (
    tester,
  ) async {
    _telaGrande(tester);
    final repo = _RepoControlado();
    await tester.pumpWidget(
      appDeTeste(TelaTreinosAluno(repository: repo), semAnimacoes: true),
    );
    await tester.pump();
    // 5 linhas de treino + o card do histórico.
    final antes = _retangulos(find.byType(EscalaToque));
    expect(antes, hasLength(6));

    repo.resposta.complete(_dados);
    await tester.pumpAndSettle();

    expect(find.byType(EsqueletoTreinoAluno), findsNothing);
    expect(find.text('Treino A'), findsOneWidget);
    final depois = _retangulos(find.byType(EscalaToque));
    expect(depois, hasLength(6));
    for (var i = 0; i < 6; i++) {
      expect((depois[i].top - antes[i].top).abs(), lessThanOrEqualTo(8));
      expect((depois[i].height - antes[i].height).abs(), lessThanOrEqualTo(8));
    }
  });

  testWidgets('seções e histórico entram em cascata', (tester) async {
    _telaGrande(tester);
    final repo = _RepoControlado()..resposta.complete(_dados);
    await tester.pumpWidget(appDeTeste(TelaTreinosAluno(repository: repo)));
    await tester.pump();
    await tester.pump();

    expect(find.byType(EntradaCascata), findsOneWidget);
    // 2 seções, 2 espaços e o histórico.
    expect(find.byType(ItemCascata), findsNWidgets(5));
    // No meio da cascata, o último bloco ainda não está totalmente visível.
    await tester.pump(const Duration(milliseconds: 100));
    final opacidades = tester
        .widgetList<FadeTransition>(
          find.descendant(
            of: find.byType(ItemCascata),
            matching: find.byType(FadeTransition),
          ),
        )
        .map((f) => f.opacity.value)
        .toList();
    expect(opacidades.last, lessThan(1));
    await tester.pumpAndSettle();
  });

  testWidgets('linha de treino e card do histórico encolhem ao pressionar', (
    tester,
  ) async {
    _telaGrande(tester);
    final repo = _RepoControlado()..resposta.complete(_dados);
    await tester.pumpWidget(appDeTeste(TelaTreinosAluno(repository: repo)));
    await tester.pumpAndSettle();

    for (final alvo in [
      find.text('Treino A'),
      find.text('Histórico de treinos'),
    ]) {
      final escala = find.ancestor(
        of: alvo,
        matching: find.byType(AnimatedScale),
      );
      expect(
        tester
            .widget<EscalaToque>(
              find.ancestor(of: alvo, matching: find.byType(EscalaToque)),
            )
            .ativo,
        isTrue,
      );
      final gesto = await tester.startGesture(tester.getCenter(alvo));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(Movimento.toque);
      expect(
        tester.widget<AnimatedScale>(escala).scale,
        Movimento.escalaPressionado,
      );
      await gesto.cancel();
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedScale>(escala).scale, 1);
    }
  });
}
