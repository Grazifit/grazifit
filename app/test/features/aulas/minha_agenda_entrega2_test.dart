// Minha agenda (professor): símbolo da marca no cabeçalho, setas de dia
// mantidas e skeleton específico com cards da mesma altura.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/botao_sair.dart';
import 'package:grazifit_app/core/design_system/components/esqueleto_cards.dart';
import 'package:grazifit_app/features/aulas/data/aulas_professor_repository.dart';
import 'package:grazifit_app/features/aulas/screens/minha_agenda_screen.dart';
import 'package:grazifit_app/features/aulas/state/aulas_providers.dart';
import 'package:grazifit_app/features/aulas/widgets/cartao_aula.dart';
import 'package:grazifit_app/features/aulas/widgets/esqueleto_minha_agenda.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../helpers/animacoes.dart';
import 'repositorio_aulas_professor_falso.dart';

final _logo = find.byWidgetPredicate(
  (w) =>
      w is Image &&
      w.image is AssetImage &&
      (w.image as AssetImage).assetName ==
          'lib/features/agendamentos/widgets/logo.png',
  description: 'Image.asset(logo.png)',
);

Widget _app(FutureOr<AgendaProfessor> Function() agenda) => ProviderScope(
  overrides: [agendaProfessorProvider.overrideWith((ref) => agenda())],
  child: MaterialApp(
    locale: const Locale('pt', 'BR'),
    supportedLocales: const [Locale('pt', 'BR'), Locale('en', 'US')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    builder: (context, child) => SemAnimacoes(child: child!),
    home: MinhaAgendaScreen(agora: () => DateTime(2026, 11, 29, 9)),
  ),
);

void _tela(WidgetTester tester, [double largura = 360]) {
  tester.view.physicalSize = Size(largura, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

AgendaProfessor _agenda() => AgendaProfessor(
  data: '2026-11-29',
  aulas: [
    aulaDeTeste(),
    aulaDeTeste(idAula: 6, horario: '09:00 - 10:00'),
    aulaDeTeste(idAula: 7, horario: '11:00 - 12:00'),
  ],
);

void main() {
  group('cabeçalho com o símbolo da marca', () {
    for (final largura in [320.0, 360.0, 412.0]) {
      testWidgets('símbolo no centro de uma linha própria com o Sair; título '
          'abaixo, à esquerda e sem encolher (largura $largura)', (
        tester,
      ) async {
        _tela(tester, largura);
        await tester.pumpWidget(_app(_agenda));
        await tester.pumpAndSettle();

        expect(_logo, findsOneWidget);
        expect(find.byType(BotaoSair), findsOneWidget);
        final titulo = find.text('Minha agenda');
        final rTitulo = tester.getRect(titulo);
        final rLogo = tester.getRect(_logo);
        final rSair = tester.getRect(find.byType(BotaoSair));

        expect(rLogo.size, const Size(32, 32));
        // Símbolo centralizado na tela, na mesma linha do Sair.
        expect((rLogo.center.dx - largura / 2).abs(), lessThanOrEqualTo(1));
        expect((rLogo.center.dy - rSair.center.dy).abs(), lessThan(8));
        expect(rSair.left, greaterThanOrEqualTo(rLogo.right));
        // Título numa linha abaixo, alinhado à esquerda.
        expect(rTitulo.top, greaterThanOrEqualTo(rLogo.bottom));
        expect(rTitulo.top, greaterThanOrEqualTo(rSair.bottom));
        expect(rTitulo.left, 20);
        // Tamanho normal: nada encolhe o título.
        expect(
          find.ancestor(of: titulo, matching: find.byType(FittedBox)),
          findsNothing,
        );
        expect(tester.widget<Text>(titulo).style!.fontSize, 26);
        expect(rTitulo.height, greaterThanOrEqualTo(26));
        // O cabeçalho fica acima das setas de dia.
        expect(
          rTitulo.bottom,
          lessThanOrEqualTo(tester.getRect(find.byTooltip('Próximo dia')).top),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('as setas de troca de dia continuam', (tester) async {
      _tela(tester);
      await tester.pumpWidget(_app(_agenda));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Dia anterior'), findsOneWidget);
      expect(find.byTooltip('Próximo dia'), findsOneWidget);
    });
  });

  group('skeleton específico da Minha agenda', () {
    testWidgets('carregando mostra cards de aula em osso (não o genérico)', (
      tester,
    ) async {
      _tela(tester);
      final pendente = Completer<AgendaProfessor>();
      await tester.pumpWidget(_app(() => pendente.future));
      await tester.pump();

      final esqueleto = find.byType(EsqueletoMinhaAgenda);
      expect(esqueleto, findsOneWidget);
      expect(find.byType(EsqueletoCards), findsNothing);
      expect(
        find.descendant(of: esqueleto, matching: find.byType(CartaoAula)),
        findsWidgets,
      );
      expect(
        find.descendant(
          of: esqueleto,
          matching: find.byWidgetPredicate((w) => w is Skeletonizer),
        ),
        findsNWidgets(2),
      );
      // O cabeçalho real continua na tela durante o carregamento.
      expect(_logo, findsOneWidget);
      expect(find.bySemanticsLabel('Carregando...'), findsOneWidget);
      expect(tester.takeException(), isNull);

      pendente.complete(_agenda());
      await tester.pumpAndSettle();
    });

    testWidgets('ao chegar as aulas, nenhum card desloca mais de 8 px', (
      tester,
    ) async {
      _tela(tester);
      final pendente = Completer<AgendaProfessor>();
      await tester.pumpWidget(_app(() => pendente.future));
      await tester.pump();
      expect(find.byType(EsqueletoMinhaAgenda), findsOneWidget);

      final antes = [
        for (var i = 0; i < 3; i++)
          tester.getRect(find.byType(CartaoAula).at(i)),
      ];

      pendente.complete(_agenda());
      await tester.pumpAndSettle();
      expect(find.byType(EsqueletoMinhaAgenda), findsNothing);
      expect(find.text('09:00 - 10:00'), findsOneWidget);

      for (var i = 0; i < 3; i++) {
        final depois = tester.getRect(find.byType(CartaoAula).at(i));
        expect(
          (depois.top - antes[i].top).abs(),
          lessThanOrEqualTo(8),
          reason: 'card $i: topo ${antes[i].top} -> ${depois.top}',
        );
        expect(
          (depois.height - antes[i].height).abs(),
          lessThanOrEqualTo(8),
          reason: 'card $i: altura ${antes[i].height} -> ${depois.height}',
        );
        expect(depois.left, antes[i].left);
        expect(depois.width, antes[i].width);
      }
    });
  });
}
