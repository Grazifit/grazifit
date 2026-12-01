// Agenda do aluno: skeleton específico, estabilidade do
// layout, cascata e escala de toque nos cards.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/entrada_cascata.dart';
import 'package:grazifit_app/core/design_system/components/escala_toque.dart';
import 'package:grazifit_app/core/design_system/tokens/movimento.dart';
import 'package:grazifit_app/features/agendamentos/data/agenda_repository.dart';
import 'package:grazifit_app/features/agendamentos/data/agendamento.dart';
import 'package:grazifit_app/features/agendamentos/data/aula.dart';
import 'package:grazifit_app/features/agendamentos/screens/tela_agenda_aluno.dart';
import 'package:grazifit_app/features/agendamentos/widgets/esqueleto_agenda_aluno.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../helpers/animacoes.dart';

final _agora = DateTime(2026, 11, 29, 10);

Aula _aula(int id, String inicio) => Aula(
  id: id,
  data: '2026-11-29',
  horarioInicio: inicio,
  horarioFim: '23:00',
  categoria: 'musculacao',
  tipo: 'coletiva',
  vagasOcupadas: 2,
  vagasTotais: 8,
  professor: 'Carla Souza',
);

/// Repositório que só responde quando o teste completa [resposta].
class _RepoControlado implements AgendaRepository {
  final resposta = Completer<List<Aula>>();

  @override
  Future<List<Aula>> buscarAulas({required DateTime data, String? categoria}) =>
      resposta.future;

  @override
  Future<void> agendarAula(int idAula) async {}

  @override
  Future<List<Agendamento>> buscarMeusAgendamentos({
    required PeriodoAgendamento periodo,
  }) async => const [];

  @override
  Future<void> cancelarAgendamento(int idAgendamento) async {}
}

Widget _app(Widget home) => MaterialApp(
  locale: const Locale('pt', 'BR'),
  supportedLocales: const [Locale('pt', 'BR')],
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  builder: (context, child) => SemAnimacoes(child: child!),
  home: home,
);

void _telaGrande(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

List<Rect> _retangulos(WidgetTester tester, Finder finder) => [
  for (final e in finder.evaluate())
    (e.renderObject! as RenderBox).localToGlobal(Offset.zero) &
        (e.renderObject! as RenderBox).size,
];

void main() {
  testWidgets(
    'carregando mostra o skeleton da agenda, sem círculo nem dado real',
    (tester) async {
      _telaGrande(tester);
      final repo = _RepoControlado();
      await tester.pumpWidget(
        _app(TelaAgendaAluno(repository: repo, agora: () => _agora)),
      );
      await tester.pump();

      expect(find.byType(EsqueletoAgendaAluno), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is Skeletonizer), findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.bySemanticsLabel('Carregando...'), findsOneWidget);
      // Só as aulas fictícias: o skeleton reproduz a lista real de cards.
      expect(
        find.byType(CartaoClicavelAluno),
        findsNWidgets(aulasFicticiasAgendaAluno.length),
      );
      expect(find.text('Professor'), findsWidgets);
      expect(find.text('Carla Souza'), findsNothing);
      // Cards do skeleton não reagem ao toque.
      for (final escala in tester.widgetList<EscalaToque>(
        find.byType(EscalaToque),
      )) {
        expect(escala.ativo, isFalse);
      }
    },
  );

  testWidgets('ao chegar os dados, nenhum card desloca mais de 8 px', (
    tester,
  ) async {
    _telaGrande(tester);
    final repo = _RepoControlado();
    await tester.pumpWidget(
      _app(TelaAgendaAluno(repository: repo, agora: () => _agora)),
    );
    await tester.pump();
    final antes = _retangulos(tester, find.byType(CartaoClicavelAluno));
    expect(antes, hasLength(4));

    repo.resposta.complete([
      for (var i = 0; i < 4; i++) _aula(i + 1, '0$i:00'),
    ]);
    await tester.pumpAndSettle();

    expect(find.byType(EsqueletoAgendaAluno), findsNothing);
    final depois = _retangulos(tester, find.byType(CartaoClicavelAluno));
    expect(depois, hasLength(4));
    for (var i = 0; i < 4; i++) {
      expect((depois[i].top - antes[i].top).abs(), lessThanOrEqualTo(8));
      expect((depois[i].height - antes[i].height).abs(), lessThanOrEqualTo(8));
    }
  });

  testWidgets('os cards entram em cascata quando os dados chegam', (
    tester,
  ) async {
    _telaGrande(tester);
    final repo = _RepoControlado();
    await tester.pumpWidget(
      _app(TelaAgendaAluno(repository: repo, agora: () => _agora)),
    );
    repo.resposta.complete([_aula(1, '07:00'), _aula(2, '08:00')]);
    await tester.pumpAndSettle();

    expect(find.byType(EntradaCascata), findsOneWidget);
    for (final cartao in find.byType(CartaoClicavelAluno).evaluate()) {
      expect(
        find.ancestor(
          of: find.byWidget(cartao.widget),
          matching: find.byType(ItemCascata),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('card com ação encolhe ao pressionar e volta ao soltar', (
    tester,
  ) async {
    _telaGrande(tester);
    final repo = _RepoControlado()..resposta.complete([_aula(1, '07:00')]);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: TelaAgendaAluno(repository: repo, agora: () => _agora),
      ),
    );
    await tester.pumpAndSettle();

    double escala() => tester
        .widget<AnimatedScale>(
          find.descendant(
            of: find.byType(CartaoClicavelAluno),
            matching: find.byType(AnimatedScale),
          ),
        )
        .scale;

    expect(escala(), 1);
    final gesto = await tester.startGesture(
      tester.getCenter(find.byType(CartaoClicavelAluno)),
    );
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(Movimento.toque);
    expect(escala(), Movimento.escalaPressionado);
    await gesto.cancel();
    await tester.pumpAndSettle();
    expect(escala(), 1);
  });

  testWidgets('CartaoClicavelAluno sem ação não anima', (tester) async {
    await tester.pumpWidget(
      appDeTeste(
        const Center(
          child: CartaoClicavelAluno(
            onTap: null,
            child: SizedBox(width: 100, height: 100),
          ),
        ),
      ),
    );
    final gesto = await tester.startGesture(
      tester.getCenter(find.byType(CartaoClicavelAluno)),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.widget<EscalaToque>(find.byType(EscalaToque)).ativo, isFalse);
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    await gesto.up();
  });

  test('skeleton usa só aulas fictícias', () {
    for (final aula in aulasFicticiasAgendaAluno) {
      expect(aula.id, isNegative);
      expect(aula.professor, 'Professor');
    }
  });
}
