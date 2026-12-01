// Cascata e escala de toque nas telas do professor:
// Inativos, Detalhe do aluno, Vincular aluno, Histórico, Treinos do aluno e
// Chamada. Cada teste confere que os itens estão dentro de `ItemCascata`, que
// entram em cascata no tempo e que ações na tela não repetem a animação.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/entrada_cascata.dart';
import 'package:grazifit_app/core/design_system/components/escala_toque.dart';
import 'package:grazifit_app/core/design_system/tokens/movimento.dart';
import 'package:grazifit_app/features/agendamentos/screens/chamada_screen.dart';
import 'package:grazifit_app/features/aulas/state/aulas_providers.dart';
import 'package:grazifit_app/features/treinos/data/treinos_professor_repository.dart';
import 'package:grazifit_app/features/treinos/screens/historico_treinos_screen.dart';
import 'package:grazifit_app/features/treinos/screens/treinos_aluno_screen.dart';
import 'package:grazifit_app/features/treinos/state/treinos_providers.dart';
import 'package:grazifit_app/features/vinculos/data/vinculos_repository.dart';
import 'package:grazifit_app/features/vinculos/screens/aluno_detalhe_screen.dart';
import 'package:grazifit_app/features/vinculos/screens/alunos_inativos_screen.dart';
import 'package:grazifit_app/features/vinculos/screens/novo_vinculo_screen.dart';
import 'package:grazifit_app/features/vinculos/state/vinculos_providers.dart';
import 'package:shared/dtos/vinculo_dto.dart';

import '../aulas/repositorio_aulas_professor_falso.dart';

const _aluno = AlunoVinculadoDto(
  idAluno: 5,
  nome: 'Ana Lima',
  restricaoMedica: 'Asma leve',
  observacaoSaude: null,
  vinculoDesde: '2026-03-10',
  ultimaAvaliacao: '2026-11-02',
  imc: 24.5,
  ultimoPeso: 70.5,
  ultimaAltura: 1.7,
);

Future<void> _abrir(
  WidgetTester tester,
  Widget tela,
  List<Override> overrides,
) async {
  tester.view.physicalSize = const Size(400, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(home: tela),
    ),
  );
  await tester.pump(); // os dados chegam; a cascata começa
}

Finder _item(Finder texto) =>
    find.ancestor(of: texto, matching: find.byType(ItemCascata));

double _opacidade(WidgetTester tester, Finder texto) {
  final item = _item(texto);
  expect(item, findsOneWidget);
  return tester
      .widget<FadeTransition>(
        find.descendant(of: item, matching: find.byType(FadeTransition)).first,
      )
      .opacity
      .value;
}

/// Confere a cascata de [itens] (na ordem da tela), do início ao fim.
Future<void> _confereCascata(WidgetTester tester, List<Finder> itens) async {
  expect(find.byType(EntradaCascata), findsOneWidget);
  for (final t in itens) {
    expect(t, findsOneWidget);
    expect(_item(t), findsOneWidget, reason: '$t fora de ItemCascata');
  }
  await tester.pump(const Duration(milliseconds: 100));
  expect(_opacidade(tester, itens.first), inExclusiveRange(0, 1));
  expect(
    _opacidade(tester, itens.last),
    lessThan(_opacidade(tester, itens.first)),
  );
  await tester.pump(const Duration(milliseconds: 600));
  for (final t in itens) {
    expect(_opacidade(tester, t), 1);
  }
}

void main() {
  testWidgets('Inativos: alunos entram em cascata', (tester) async {
    await _abrir(tester, const AlunosInativosScreen(), [
      alunosInativosProvider.overrideWith(
        (ref) async => const [
          AlunoInativoDto(idAluno: 1, nome: 'Ana Lima', diasSemAcesso: null),
          AlunoInativoDto(idAluno: 2, nome: 'Bruno Reis', diasSemAcesso: 45),
          AlunoInativoDto(idAluno: 3, nome: 'Caio Melo', diasSemAcesso: 31),
        ],
      ),
    ]);
    await _confereCascata(tester, [
      find.text('Ana Lima'),
      find.text('Bruno Reis'),
      find.text('Caio Melo'),
    ]);
  });

  group('Detalhe do aluno', () {
    List<Override> overrides() => [
      alunoDetalheProvider(5).overrideWith((ref) async => _aluno),
    ];

    testWidgets('ações de acompanhamento entram em cascata', (tester) async {
      await _abrir(tester, const AlunoDetalheScreen(idAluno: 5), overrides());
      await _confereCascata(tester, [
        find.text('Treinos do aluno'),
        find.text('Avaliação física'),
        find.text('Histórico de treinos'),
      ]);
    });

    testWidgets('"Informações de saúde" encolhe ao tocar e volta; abrir '
        'e fechar não repete a cascata', (tester) async {
      await _abrir(tester, const AlunoDetalheScreen(idAluno: 5), overrides());
      await tester.pumpAndSettle();

      final titulo = find.text('Informações de saúde');
      final escala = find.descendant(
        of: find.ancestor(of: titulo, matching: find.byType(EscalaToque)),
        matching: find.byType(AnimatedScale),
      );
      expect(escala, findsOneWidget);
      expect(
        tester
            .widget<EscalaToque>(
              find.ancestor(of: titulo, matching: find.byType(EscalaToque)),
            )
            .ativo,
        isTrue,
      );

      final gesto = await tester.startGesture(tester.getCenter(titulo));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        tester.widget<AnimatedScale>(escala).scale,
        Movimento.escalaPressionado,
      );
      await gesto.up();
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedScale>(escala).scale, 1);
      // O toque abriu/fechou a seção; a cascata não tocou de novo.
      expect(find.text('Asma leve'), findsNothing);
      expect(_opacidade(tester, find.text('Treinos do aluno')), 1);
    });
  });

  testWidgets('Vincular aluno: lista entra em cascata e escolher um aluno não '
      'repete a animação', (tester) async {
    await _abrir(tester, const NovoVinculoScreen(), [
      alunosDisponiveisProvider.overrideWith(
        (ref, busca) async => const PaginaVinculos(
          itens: [
            AlunoDisponivelDto(idAluno: 9, nome: 'Carla Nunes'),
            AlunoDisponivelDto(idAluno: 10, nome: 'Davi Souza'),
            AlunoDisponivelDto(idAluno: 11, nome: 'Eva Prado'),
          ],
          total: 3,
        ),
      ),
    ]);
    await _confereCascata(tester, [
      find.text('Carla Nunes'),
      find.text('Davi Souza'),
      find.text('Eva Prado'),
    ]);

    await tester.tap(find.text('Davi Souza'));
    await tester.pump();
    for (final nome in ['Carla Nunes', 'Davi Souza', 'Eva Prado']) {
      expect(_opacidade(tester, find.text(nome)), 1);
    }
  });

  testWidgets('Histórico: execuções entram em cascata', (tester) async {
    await _abrir(tester, const HistoricoTreinosScreen(idAluno: 5), [
      alunoDetalheProvider(5).overrideWith((ref) async => _aluno),
      historicoAlunoProvider(5).overrideWith(
        (ref) async => const HistoricoAluno(
          total: 3,
          execucoes: [
            ExecucaoTreino(
              treino: 'Treino A',
              data: '2026-11-28',
              concluido: true,
            ),
            ExecucaoTreino(
              treino: 'Treino B',
              data: '2026-11-27',
              concluido: false,
            ),
            ExecucaoTreino(
              treino: 'Treino C',
              data: '2026-11-26',
              concluido: true,
            ),
          ],
        ),
      ),
    ]);
    await _confereCascata(tester, [
      find.textContaining('Treino A'),
      find.textContaining('Treino B'),
      find.textContaining('Treino C'),
    ]);
  });

  testWidgets('Treinos do aluno: treinos entram em cascata', (tester) async {
    await _abrir(tester, const TreinosAlunoScreen(idAluno: 5), [
      alunoDetalheProvider(5).overrideWith((ref) async => _aluno),
      treinosDoAlunoProvider(5).overrideWith(
        (ref) async => const [
          TreinoDoAluno(id: '1', nome: 'Treino A', concluidoHoje: true),
          TreinoDoAluno(id: '2', nome: 'Treino B', concluidoHoje: false),
          TreinoDoAluno(id: '3', nome: 'Treino C', concluidoHoje: false),
        ],
      ),
    ]);
    await _confereCascata(tester, [
      find.text('Treino A'),
      find.text('Treino B'),
      find.text('Treino C'),
    ]);
  });

  testWidgets('Chamada: alunos entram em cascata e marcar presença não '
      'repete a animação', (tester) async {
    await _abrir(tester, const ChamadaScreen(idAula: 5), [
      detalheAulaProvider(5).overrideWith(
        (ref) async => detalheDeTeste(
          alunos: [
            alunoDeTeste(1, 'Ana Lima'),
            alunoDeTeste(2, 'Bruno Reis'),
            alunoDeTeste(3, 'Caio Melo'),
          ],
        ),
      ),
    ]);
    await _confereCascata(tester, [
      find.text('Ana Lima'),
      find.text('Bruno Reis'),
      find.text('Caio Melo'),
    ]);

    await tester.tap(find.text('Presente').first);
    await tester.pump();
    expect(find.text('1 de 3 marcados'), findsOneWidget);
    for (final nome in ['Ana Lima', 'Bruno Reis', 'Caio Melo']) {
      expect(_opacidade(tester, find.text(nome)), 1);
    }
  });
}
