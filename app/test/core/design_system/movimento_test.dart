// Testes da base de movimento e carregamento: skeleton no EstadoAsync,
// cascata, transição global, toque e reduzir animações.

import 'package:flutter/gestures.dart' show kPressTimeout;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/barra_abas_animada.dart';
import 'package:grazifit_app/core/design_system/components/cartao_lista.dart';
import 'package:grazifit_app/core/design_system/components/entrada_cascata.dart';
import 'package:grazifit_app/core/design_system/components/escala_toque.dart';
import 'package:grazifit_app/core/design_system/components/esqueleto_cards.dart';
import 'package:grazifit_app/core/design_system/components/transicao_tela.dart';
import 'package:grazifit_app/core/design_system/tokens/movimento.dart';
import 'package:grazifit_app/core/routing/navegacao_abas.dart';
import 'package:grazifit_app/core/state/estado_async.dart';
import 'package:grazifit_app/features/aulas/widgets/cartao_aula.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../helpers/animacoes.dart';

/// Skeletonizer (inclusive o `Skeletonizer.zone`, que é uma subclasse).
final _skeletonizer = find.byWidgetPredicate((w) => w is Skeletonizer);

/// Opacidade atual do item [indice] da cascata.
double _opacidadeItem(WidgetTester tester, int indice) {
  final fade = tester.widget<FadeTransition>(
    find
        .descendant(
          of: find.byType(ItemCascata).at(indice),
          matching: find.byType(FadeTransition),
        )
        .first,
  );
  return fade.opacity.value;
}

/// Escala atual do [EscalaToque] que contém [alvo].
double _escala(WidgetTester tester, Finder alvo) {
  final escala = tester.widget<AnimatedScale>(
    find.ancestor(of: alvo, matching: find.byType(AnimatedScale)).first,
  );
  return escala.scale;
}

Widget _lista(int quantidade) => ListView(
  children: [
    for (var i = 0; i < quantidade; i++)
      ItemCascata(
        indice: i,
        child: SizedBox(height: 40, child: Text('item $i')),
      ),
  ],
);

void main() {
  group('skeleton no EstadoAsync', () {
    testWidgets('carregando mostra skeleton de cards, sem círculo', (
      tester,
    ) async {
      await tester.pumpWidget(
        appDeTeste(
          Scaffold(
            body: EstadoAsync<List<int>>(
              valor: const AsyncLoading(),
              dados: (_) => const Text('dados'),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(EsqueletoCards), findsOneWidget);
      expect(find.byType(EsqueletoCard), findsWidgets);
      expect(_skeletonizer, findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.bySemanticsLabel(TextosEstado.carregando), findsOneWidget);
    });

    testWidgets('a tela pode passar um skeleton específico', (tester) async {
      await tester.pumpWidget(
        appDeTeste(
          Scaffold(
            body: EstadoAsync<List<int>>(
              valor: const AsyncLoading(),
              dados: (_) => const Text('dados'),
              esqueleto: const Text('skeleton da tela'),
            ),
          ),
        ),
      );

      expect(find.text('skeleton da tela'), findsOneWidget);
      expect(find.byType(EsqueletoCards), findsNothing);
    });

    testWidgets('com dados, o skeleton sai e os dados aparecem', (
      tester,
    ) async {
      await tester.pumpWidget(
        appDeTeste(
          Scaffold(
            body: EstadoAsync<List<int>>(
              valor: const AsyncData([1]),
              dados: (_) => const Text('dados'),
            ),
          ),
        ),
      );

      expect(find.text('dados'), findsOneWidget);
      expect(_skeletonizer, findsNothing);
    });

    testWidgets('skeleton cabe em área de altura livre (Column)', (
      tester,
    ) async {
      await tester.pumpWidget(
        appDeTeste(
          Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  EstadoAsync<List<int>>(
                    valor: const AsyncLoading(),
                    dados: (_) => const Text('dados'),
                  ),
                ],
              ),
            ),
          ),
          semAnimacoes: true,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(EsqueletoCard), findsWidgets);
    });

    testWidgets('com animações, o brilho fica rodando', (tester) async {
      await tester.pumpWidget(appDeTeste(const EsqueletoCards()));
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.binding.hasScheduledFrame, isTrue);
      expect(_skeletonizer, findsOneWidget);
      expect(tester.state(_skeletonizer), isA<SkeletonizerState>());
    });
  });

  group('entrada em cascata', () {
    testWidgets('itens entram em cascata e terminam em até 700 ms', (
      tester,
    ) async {
      await tester.pumpWidget(
        appDeTeste(Scaffold(body: EntradaCascata(child: _lista(3)))),
      );

      expect(_opacidadeItem(tester, 0), 0);
      await tester.pump(const Duration(milliseconds: 100));
      // O primeiro já começou; o terceiro ainda espera ou está mais atrás.
      expect(_opacidadeItem(tester, 0), greaterThan(0));
      expect(_opacidadeItem(tester, 2), lessThan(_opacidadeItem(tester, 0)));

      await tester.pump(const Duration(milliseconds: 600));
      for (var i = 0; i < 3; i++) {
        expect(_opacidadeItem(tester, i), 1);
      }
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    test('tempos respeitam os limites de duração', () {
      expect(
        Movimento.atrasoCascata,
        lessThanOrEqualTo(const Duration(milliseconds: 50)),
      );
      expect(Movimento.limiteCascata, 8);
      expect(
        duracaoTotalCascata,
        lessThanOrEqualTo(const Duration(milliseconds: 700)),
      );
      for (final d in [
        Movimento.entradaItem,
        Movimento.toque,
        Movimento.padrao,
        Movimento.transicaoTela,
      ]) {
        expect(d.inMilliseconds, inInclusiveRange(200, 350));
      }
    });

    test('só os 8 primeiros entram em cascata; os demais entram juntos', () {
      final oitavo = ItemCascata.intervalo(7);
      expect(ItemCascata.intervalo(8).begin, oitavo.begin);
      expect(ItemCascata.intervalo(30).begin, oitavo.begin);
      expect(ItemCascata.intervalo(1).begin, greaterThan(0));
      expect(ItemCascata.intervalo(7).end, lessThanOrEqualTo(1));
    });

    testWidgets('não repete ao voltar para uma aba já visitada', (
      tester,
    ) async {
      var aba = 0;
      late StateSetter trocar;
      await tester.pumpWidget(
        appDeTeste(
          StatefulBuilder(
            builder: (context, setState) {
              trocar = setState;
              return NavegacaoAbas(
                indiceAtual: aba,
                totalAbas: 2,
                pagina: (i) => i == 0
                    ? EntradaCascata(child: _lista(3))
                    : const Text('outra aba'),
                barraInferior: const SizedBox(height: 10),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_opacidadeItem(tester, 2), 1);

      trocar(() => aba = 1);
      await tester.pumpAndSettle();
      trocar(() => aba = 0);
      await tester.pump();

      // Logo no 1º quadro após voltar, os itens já estão prontos.
      for (var i = 0; i < 3; i++) {
        expect(_opacidadeItem(tester, i), 1);
      }
    });

    testWidgets('toca de novo quando chegam dados novos (chave muda)', (
      tester,
    ) async {
      Widget tela(String dia) => appDeTeste(
        Scaffold(
          body: EntradaCascata(chave: dia, child: _lista(2)),
        ),
      );

      await tester.pumpWidget(tela('2026-12-01'));
      await tester.pumpAndSettle();
      expect(_opacidadeItem(tester, 0), 1);

      // Mesma chave: não anima.
      await tester.pumpWidget(tela('2026-12-01'));
      await tester.pump();
      expect(_opacidadeItem(tester, 0), 1);

      // Dia novo: anima de novo.
      await tester.pumpWidget(tela('2026-12-02'));
      await tester.pump();
      expect(_opacidadeItem(tester, 0), lessThan(1));
      await tester.pumpAndSettle();
      expect(_opacidadeItem(tester, 0), 1);
    });

    testWidgets('trocar a chave no meio da cascata não apaga os itens', (
      tester,
    ) async {
      Widget tela(String busca) => appDeTeste(
        Scaffold(
          body: EntradaCascata(chave: busca, child: _lista(3)),
        ),
      );

      await tester.pumpWidget(tela('a'));
      await tester.pump(const Duration(milliseconds: 200));
      final antes = [for (var i = 0; i < 3; i++) _opacidadeItem(tester, i)];
      expect(antes[0], inExclusiveRange(0.5, 1));

      // Dado novo (ex.: mais uma letra na busca) com a cascata em andamento.
      await tester.pumpWidget(tela('ab'));
      await tester.pump();
      for (var i = 0; i < 3; i++) {
        // Nenhum item volta para trás (sem quadro invisível).
        expect(_opacidadeItem(tester, i), greaterThanOrEqualTo(antes[i]));
      }

      // E a cascata termina dentro do prazo máximo da entrada da lista.
      await tester.pump(const Duration(milliseconds: 500));
      for (var i = 0; i < 3; i++) {
        expect(_opacidadeItem(tester, i), 1);
      }
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('fora de EntradaCascata, o item aparece direto', (
      tester,
    ) async {
      await tester.pumpWidget(appDeTeste(Scaffold(body: _lista(1))));
      expect(
        find.descendant(
          of: find.byType(ItemCascata),
          matching: find.byType(FadeTransition),
        ),
        findsNothing,
      );
      expect(find.text('item 0'), findsOneWidget);
    });
  });

  group('feedback de toque', () {
    testWidgets('ItemLista com onTap encolhe ao pressionar e volta ao soltar', (
      tester,
    ) async {
      var toques = 0;
      await tester.pumpWidget(
        appDeTeste(
          Scaffold(
            body: CartaoLista(
              itens: [ItemLista(titulo: 'Clicável', onTap: () => toques++)],
            ),
          ),
        ),
      );
      final alvo = find.text('Clicável');
      expect(_escala(tester, alvo), 1);

      final gesto = await tester.startGesture(tester.getCenter(alvo));
      await tester.pump(kPressTimeout);
      await tester.pump(const Duration(milliseconds: 300));
      expect(_escala(tester, alvo), Movimento.escalaPressionado);
      // O ripple do InkWell continua.
      expect(find.byType(InkWell), findsOneWidget);

      await gesto.up();
      await tester.pumpAndSettle();
      expect(_escala(tester, alvo), 1);
      expect(toques, 1);
    });

    testWidgets('ItemLista sem onTap não anima', (tester) async {
      await tester.pumpWidget(
        appDeTeste(
          const Scaffold(
            body: CartaoLista(itens: [ItemLista(titulo: 'Fixo')]),
          ),
        ),
      );
      final alvo = find.text('Fixo');
      final gesto = await tester.startGesture(tester.getCenter(alvo));
      await tester.pump(kPressTimeout);
      await tester.pump(const Duration(milliseconds: 300));
      expect(_escala(tester, alvo), 1);
      await gesto.up();
    });

    Widget cartaoAula({VoidCallback? onTap}) => CartaoAula(
      horario: '07:00 - 08:00',
      modalidade: 'Pilates',
      professor: 'Grazi',
      vagasOcupadas: 2,
      vagasTotais: 10,
      onTap: onTap,
    );

    testWidgets('CartaoAula com onTap encolhe ao pressionar', (tester) async {
      await tester.pumpWidget(
        appDeTeste(Scaffold(body: cartaoAula(onTap: () {}))),
      );
      final alvo = find.text('07:00 - 08:00');
      final gesto = await tester.startGesture(tester.getCenter(alvo));
      await tester.pump(kPressTimeout);
      await tester.pump(const Duration(milliseconds: 300));
      expect(_escala(tester, alvo), Movimento.escalaPressionado);
      await gesto.up();
      await tester.pumpAndSettle();
      expect(_escala(tester, alvo), 1);
    });

    testWidgets('CartaoAula sem onTap não anima', (tester) async {
      await tester.pumpWidget(appDeTeste(Scaffold(body: cartaoAula())));
      final alvo = find.text('07:00 - 08:00');
      final gesto = await tester.startGesture(tester.getCenter(alvo));
      await tester.pump(kPressTimeout);
      await tester.pump(const Duration(milliseconds: 300));
      expect(_escala(tester, alvo), 1);
      await gesto.up();
    });

    testWidgets('rolagem cancela a escala', (tester) async {
      await tester.pumpWidget(
        appDeTeste(
          Scaffold(
            body: ListView(
              children: [
                ItemLista(titulo: 'Clicável', onTap: () {}),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      );
      final alvo = find.text('Clicável');
      final gesto = await tester.startGesture(tester.getCenter(alvo));
      await tester.pump(kPressTimeout);
      await tester.pump(const Duration(milliseconds: 300));
      // Antes de rolar, o card precisa ter encolhido de fato.
      expect(_escala(tester, alvo), Movimento.escalaPressionado);
      await gesto.moveBy(const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(_escala(tester, alvo), 1);
      await gesto.up();
      await tester.pumpAndSettle();
    });
  });

  group('transição global', () {
    testWidgets('push desliza e faz fade, e termina em 300 ms', (tester) async {
      final chaveNav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: chaveNav,
          theme: ThemeData(pageTransitionsTheme: temaTransicaoTelas),
          home: const Text('início'),
        ),
      );
      chaveNav.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Text('tela nova')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final fade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.text('tela nova'),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, inExclusiveRange(0, 1));
      expect(
        find.ancestor(
          of: find.text('tela nova'),
          matching: find.byType(SlideTransition),
        ),
        findsWidgets,
      );

      // Termina no tempo do token (300 ms), totalmente visível.
      await tester.pump(const Duration(milliseconds: 201));
      expect(fade.opacity.value, 1);
      await tester.pumpAndSettle();
    });

    test('tema usa a mesma transição em todas as plataformas', () {
      for (final plataforma in TargetPlatform.values) {
        expect(
          temaTransicaoTelas.builders[plataforma],
          isA<TransicaoDeslizarFade>(),
        );
      }
      expect(
        const TransicaoDeslizarFade().transitionDuration,
        Movimento.transicaoTela,
      );
    });
  });

  group('reduzir animações', () {
    testWidgets('helpers de duração devolvem zero', (tester) async {
      late Duration geral;
      late Duration abas;
      await tester.pumpWidget(
        appDeTeste(
          Builder(
            builder: (context) {
              geral = duracaoAnimacao(context, Movimento.entradaItem);
              abas = duracaoAnimacaoAbas(context);
              return const SizedBox();
            },
          ),
          semAnimacoes: true,
        ),
      );
      expect(geral, Duration.zero);
      expect(abas, Duration.zero);
    });

    testWidgets('skeleton fica parado (pumpAndSettle termina)', (tester) async {
      await tester.pumpWidget(
        appDeTeste(
          Scaffold(
            body: EstadoAsync<List<int>>(
              valor: const AsyncLoading(),
              dados: (_) => const Text('dados'),
            ),
          ),
          semAnimacoes: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EsqueletoCards), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
      late PaintingEffect efeito;
      await tester.pumpWidget(
        appDeTeste(
          Builder(
            builder: (context) {
              efeito = efeitoEsqueleto(context);
              return const SizedBox();
            },
          ),
          semAnimacoes: true,
        ),
      );
      expect(efeito, isA<SolidColorEffect>());
      expect(efeito.duration, Duration.zero);
    });

    testWidgets('cascata aparece pronta no 1º quadro', (tester) async {
      await tester.pumpWidget(
        appDeTeste(
          Scaffold(body: EntradaCascata(child: _lista(3))),
          semAnimacoes: true,
        ),
      );
      for (var i = 0; i < 3; i++) {
        expect(_opacidadeItem(tester, i), 1);
      }
    });

    testWidgets('toque usa duração zero', (tester) async {
      await tester.pumpWidget(
        appDeTeste(
          Scaffold(
            body: ItemLista(titulo: 'Clicável', onTap: () {}),
          ),
          semAnimacoes: true,
        ),
      );
      final escala = tester.widget<AnimatedScale>(
        find.ancestor(
          of: find.text('Clicável'),
          matching: find.byType(AnimatedScale),
        ),
      );
      expect(escala.duration, Duration.zero);
      expect(find.byType(EscalaToque), findsOneWidget);
    });

    testWidgets('transição de tela não anima', (tester) async {
      final chaveNav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: chaveNav,
          theme: ThemeData(pageTransitionsTheme: temaTransicaoTelas),
          builder: (context, child) => SemAnimacoes(child: child!),
          home: const Text('início'),
        ),
      );
      chaveNav.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Text('tela nova')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Sem slide/fade do nosso builder em volta da tela nova.
      final transicoes = find.ancestor(
        of: find.text('tela nova'),
        matching: find.byType(SlideTransition),
      );
      expect(transicoes, findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('ao voltar (pop), a tela some na hora', (tester) async {
      final chaveNav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: chaveNav,
          theme: ThemeData(pageTransitionsTheme: temaTransicaoTelas),
          builder: (context, child) => SemAnimacoes(child: child!),
          home: const Scaffold(body: Text('início')),
        ),
      );
      chaveNav.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('tela nova')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('tela nova'), findsOneWidget);
      expect(find.text('início'), findsNothing);

      chaveNav.currentState!.pop();
      await tester.pump();
      // Já no 1º quadro a tela que saiu não aparece e a anterior está à mostra.
      expect(find.text('tela nova'), findsNothing);
      expect(find.text('início'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('tela nova'), findsNothing);
      expect(find.text('início').hitTestable(), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('início').hitTestable(), findsOneWidget);
    });
  });
}
