// Meus alunos (professor): símbolo da marca no cabeçalho, linha de resumo,
// "Vincular aluno" mantido, skeleton específico e cascata da lista.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/botao_sair.dart';
import 'package:grazifit_app/core/design_system/components/campo_busca.dart';
import 'package:grazifit_app/core/design_system/components/cartao_lista.dart';
import 'package:grazifit_app/core/design_system/components/chip_filtro.dart';
import 'package:grazifit_app/core/design_system/components/entrada_cascata.dart';
import 'package:grazifit_app/core/design_system/components/esqueleto_cards.dart';
import 'package:grazifit_app/core/design_system/components/texto_apoio.dart';
import 'package:grazifit_app/features/vinculos/screens/meus_alunos_screen.dart';
import 'package:grazifit_app/features/vinculos/state/vinculos_providers.dart';
import 'package:grazifit_app/features/vinculos/widgets/esqueleto_meus_alunos.dart';
import 'package:shared/dtos/vinculo_dto.dart';

import '../../helpers/animacoes.dart';
import 'vinculos_repository_test.dart' show vinculoJson;

final _logo = find.byWidgetPredicate(
  (w) =>
      w is Image &&
      w.image is AssetImage &&
      (w.image as AssetImage).assetName ==
          'lib/features/agendamentos/widgets/logo.png',
  description: 'Image.asset(logo.png)',
);

List<VinculoDto> _alunos(int n) => [
  for (var i = 0; i < n; i++)
    VinculoDto.fromJson(
      vinculoJson(
        i + 1,
        'Aluno ${String.fromCharCode(65 + i)}',
        idAluno: i + 101,
        ultimaAvaliacao: i.isEven ? '2026-11-02' : null,
      ),
    ),
];

void _tela(WidgetTester tester, [double largura = 360]) {
  tester.view.physicalSize = Size(largura, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Abre a tela; [chamadas] conta quantas vezes a lista foi pedida.
Future<void> _abrir(
  WidgetTester tester,
  FutureOr<List<VinculoDto>> Function() lista, {
  List<String>? chamadas,
  bool semAnimacoes = true,
  double largura = 360,
}) async {
  _tela(tester, largura);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        meusAlunosProvider.overrideWith((ref, busca) {
          chamadas?.add(busca);
          return lista();
        }),
      ],
      child: appDeTeste(
        const MeusAlunosScreen(mostrarNavegacaoInferior: false),
        semAnimacoes: semAnimacoes,
      ),
    ),
  );
}

/// Opacidade do `ItemCascata` que envolve o aluno [nome].
double _opacidade(WidgetTester tester, String nome) {
  final item = find.ancestor(
    of: find.text(nome),
    matching: find.byType(ItemCascata),
  );
  expect(item, findsOneWidget);
  return tester
      .widget<FadeTransition>(
        find.descendant(of: item, matching: find.byType(FadeTransition)).first,
      )
      .opacity
      .value;
}

void main() {
  group('cabeçalho com o símbolo da marca', () {
    for (final largura in [320.0, 360.0, 412.0]) {
      testWidgets('símbolo no centro de uma linha própria com o Sair; título '
          'abaixo, à esquerda e sem encolher (largura $largura)', (
        tester,
      ) async {
        await _abrir(tester, () => _alunos(2), largura: largura);
        await tester.pumpAndSettle();

        expect(_logo, findsOneWidget);
        expect(find.byType(BotaoSair), findsOneWidget);
        final titulo = find.text('Meus alunos');
        final rTitulo = tester.getRect(titulo);
        final rLogo = tester.getRect(_logo);
        final rSair = tester.getRect(find.byType(BotaoSair));
        expect(rLogo.size, const Size(32, 32));
        expect((rLogo.center.dx - largura / 2).abs(), lessThanOrEqualTo(1));
        expect((rLogo.center.dy - rSair.center.dy).abs(), lessThan(8));
        expect(rSair.left, greaterThanOrEqualTo(rLogo.right));
        expect(rTitulo.top, greaterThanOrEqualTo(rLogo.bottom));
        expect(rTitulo.top, greaterThanOrEqualTo(rSair.bottom));
        expect(rTitulo.left, 20);
        expect(
          find.ancestor(of: titulo, matching: find.byType(FittedBox)),
          findsNothing,
        );
        expect(tester.widget<Text>(titulo).style!.fontSize, 28);
        expect(rTitulo.height, greaterThanOrEqualTo(28));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('linha de resumo', () {
    testWidgets('plural: "N alunos com vínculo ativo" logo abaixo do título, '
        'sem nova chamada à API', (tester) async {
      final chamadas = <String>[];
      await _abrir(tester, () => _alunos(3), chamadas: chamadas);
      await tester.pumpAndSettle();

      final resumo = find.text('3 alunos com vínculo ativo');
      expect(resumo, findsOneWidget);
      // Estilo de texto de apoio (pequeno e cinza).
      expect(
        find.ancestor(of: resumo, matching: find.byType(TextoApoio)),
        findsOneWidget,
      );
      final rTitulo = tester.getRect(find.text('Meus alunos'));
      final rResumo = tester.getRect(resumo);
      final rBusca = tester.getRect(find.byType(CampoBusca));
      expect(rResumo.top, greaterThan(rTitulo.bottom));
      expect(rResumo.bottom, lessThan(rBusca.top));
      expect(rResumo.left, rTitulo.left);
      // N vem da lista já carregada: uma consulta só.
      expect(chamadas, ['']);
    });

    testWidgets('singular: "1 aluno com vínculo ativo"', (tester) async {
      await _abrir(tester, () => _alunos(1));
      await tester.pumpAndSettle();

      expect(find.text('1 aluno com vínculo ativo'), findsOneWidget);
      expect(find.textContaining('alunos com vínculo ativo'), findsNothing);
    });

    testWidgets('botão "Vincular aluno" continua na tela', (tester) async {
      await _abrir(tester, () => _alunos(2));
      await tester.pumpAndSettle();

      expect(find.text('Vincular aluno'), findsOneWidget);
    });
  });

  group('skeleton específico de Meus alunos', () {
    testWidgets('carregando: resumo e lista em osso; busca e chips reais', (
      tester,
    ) async {
      final pendente = Completer<List<VinculoDto>>();
      await _abrir(tester, () => pendente.future);
      await tester.pump();

      expect(find.byType(EsqueletoContagemAlunos), findsOneWidget);
      final lista = find.byType(EsqueletoListaMeusAlunos);
      expect(lista, findsOneWidget);
      expect(find.byType(EsqueletoCards), findsNothing);
      expect(
        find.descendant(of: lista, matching: find.byType(ItemLista)),
        findsWidgets,
      );
      expect(find.byType(CampoBusca), findsOneWidget);
      expect(find.byType(ChipFiltro), findsNWidgets(2));
      // Só dados fictícios.
      expect(find.textContaining('Aluno A'), findsNothing);
      // O leitor de tela ouve "Carregando..." uma vez só (o resumo em osso
      // fica fora da semântica).
      expect(find.bySemanticsLabel('Carregando...'), findsOneWidget);
      expect(tester.takeException(), isNull);

      pendente.complete(_alunos(2));
      await tester.pumpAndSettle();
      expect(find.byType(EsqueletoContagemAlunos), findsNothing);
      expect(find.byType(EsqueletoListaMeusAlunos), findsNothing);
    });

    testWidgets('ao chegar os dados, nada desloca mais de 8 px', (
      tester,
    ) async {
      final pendente = Completer<List<VinculoDto>>();
      await _abrir(tester, () => pendente.future);
      await tester.pump();

      Rect resumo() => tester.getRect(
        find.byWidgetPredicate(
          (w) => w is TextoApoio && w.texto.contains('com vínculo ativo'),
        ),
      );
      Rect primeiro() => tester.getRect(find.byType(ItemLista).first);
      Rect segundo() => tester.getRect(find.byType(ItemLista).at(1));
      Rect busca() => tester.getRect(find.byType(CampoBusca));
      Rect vincular() => tester.getRect(find.text('Vincular aluno'));

      final antes = {
        'resumo': resumo(),
        'busca': busca(),
        '1º aluno': primeiro(),
        '2º aluno': segundo(),
        'vincular': vincular(),
      };

      pendente.complete(_alunos(3));
      await tester.pumpAndSettle();
      expect(find.text('3 alunos com vínculo ativo'), findsOneWidget);

      final depois = {
        'resumo': resumo(),
        'busca': busca(),
        '1º aluno': primeiro(),
        '2º aluno': segundo(),
        'vincular': vincular(),
      };
      for (final nome in antes.keys) {
        expect(
          (depois[nome]!.top - antes[nome]!.top).abs(),
          lessThanOrEqualTo(8),
          reason: '$nome: topo ${antes[nome]!.top} -> ${depois[nome]!.top}',
        );
        if (nome != 'resumo') {
          expect(
            (depois[nome]!.height - antes[nome]!.height).abs(),
            lessThanOrEqualTo(8),
            reason:
                '$nome: altura ${antes[nome]!.height} -> '
                '${depois[nome]!.height}',
          );
        }
      }
    });
  });

  group('cascata da lista', () {
    testWidgets('os alunos entram em cascata quando a lista chega', (
      tester,
    ) async {
      await _abrir(tester, () => _alunos(3), semAnimacoes: false);
      await tester.pump(); // dados chegam; a cascata começa

      expect(find.byType(EntradaCascata), findsOneWidget);
      expect(
        tester.widget<EntradaCascata>(find.byType(EntradaCascata)).chave,
        '',
      );
      for (final nome in ['Aluno A', 'Aluno B', 'Aluno C']) {
        expect(
          find.ancestor(
            of: find.text(nome),
            matching: find.byType(ItemCascata),
          ),
          findsOneWidget,
        );
      }

      await tester.pump(const Duration(milliseconds: 100));
      expect(_opacidade(tester, 'Aluno A'), inExclusiveRange(0, 1));
      expect(
        _opacidade(tester, 'Aluno C'),
        lessThan(_opacidade(tester, 'Aluno A')),
      );

      await tester.pump(const Duration(milliseconds: 600));
      for (final nome in ['Aluno A', 'Aluno B', 'Aluno C']) {
        expect(_opacidade(tester, nome), 1);
      }
    });

    testWidgets('tocar num aluno encolhe o card (EscalaToque ativo)', (
      tester,
    ) async {
      await _abrir(tester, () => _alunos(1), semAnimacoes: false);
      await tester.pumpAndSettle();

      final escala = find.ancestor(
        of: find.text('Aluno A'),
        matching: find.byType(AnimatedScale),
      );
      final gesto = await tester.startGesture(
        tester.getCenter(find.text('Aluno A')),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.widget<AnimatedScale>(escala.first).scale, 0.97);
      await gesto.cancel();
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedScale>(escala.first).scale, 1);
    });
  });
}
