// Cards e linhas clicáveis próprios das telas de admin encolhem ao
// pressionar; sem ação, não animam.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/entrada_cascata.dart';
import 'package:grazifit_app/core/design_system/components/escala_toque.dart';
import 'package:grazifit_app/core/design_system/tokens/movimento.dart';
import 'package:grazifit_app/features/aulas/data/aulas_admin_data.dart';
import 'package:grazifit_app/features/aulas/screens/tela_aulas_admin.dart';
import 'package:grazifit_app/features/exercicios/screens/biblioteca_exercicios_admin_screen.dart';
import 'package:grazifit_app/features/exercicios/state/biblioteca_exercicios_admin_state.dart';
import 'package:grazifit_app/features/pessoas/data/usuarios_admin_data.dart';
import 'package:grazifit_app/features/pessoas/screens/tela_usuarios_admin.dart';
import 'package:grazifit_app/features/treinos/screens/montar_treino_livre_admin_screen.dart';
import 'package:grazifit_app/features/treinos/screens/selecao_pessoa_admin_screen.dart';
import 'package:grazifit_app/features/treinos/screens/treino_livre_detalhe_admin_screen.dart';
import 'package:grazifit_app/features/treinos/screens/treinos_livres_admin_screen.dart';
import 'package:grazifit_app/features/treinos/screens/treinos_personalizados_admin_screen.dart';
import 'package:grazifit_app/features/treinos/state/treino_livre_detalhe_admin_state.dart';
import 'package:grazifit_app/features/treinos/state/treinos_livres_admin_state.dart';
import 'package:grazifit_app/features/treinos/state/treinos_personalizados_admin_state.dart';

import '../helpers/animacoes.dart';

void _telaGrande(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

EscalaToque _escalaDe(WidgetTester tester, Finder alvo) => tester.widget(
  find.ancestor(of: alvo, matching: find.byType(EscalaToque)).first,
);

double _valorEscala(WidgetTester tester, Finder alvo) => tester
    .widget<AnimatedScale>(
      find.ancestor(of: alvo, matching: find.byType(AnimatedScale)).first,
    )
    .scale;

/// Pressiona [alvo], confere a escala e solta (cancelando o toque).
Future<void> _pressionaEConfere(
  WidgetTester tester,
  Finder alvo, {
  required bool anima,
}) async {
  expect(_escalaDe(tester, alvo).ativo, anima);
  final gesto = await tester.startGesture(tester.getCenter(alvo));
  await tester.pump(const Duration(milliseconds: 150));
  await tester.pump(Movimento.toque);
  expect(_valorEscala(tester, alvo), anima ? Movimento.escalaPressionado : 1);
  await gesto.cancel();
  await tester.pumpAndSettle();
  expect(_valorEscala(tester, alvo), 1);
}

const _aula = AulaListaAdminData(
  id: 1,
  horarioInicio: '07:00',
  horarioFim: '08:00',
  modalidade: 'Pilates',
  formato: 'Em grupo',
  vagasOcupadas: 2,
  vagasTotais: 8,
  cancelada: false,
);

const _treinoLivre = TreinoLivreAdminItem(
  id: 1,
  nome: 'Full body',
  tipo: 'forca',
);

const _personalizado = TreinoPersonalizadoAdminItem(
  id: 2,
  nome: 'Treino da Ana',
  tipo: 'forca',
  alunoNome: 'Ana',
  professorNome: 'Carla',
);

const _detalhe = TreinoLivreDetalheAdminData(
  id: 3,
  nome: 'Full body',
  tipo: 'forca',
  exercicios: [
    ExercicioDoTreinoAdminItem(
      idExercicio: 4,
      nome: 'Supino reto',
      dificuldade: 'iniciante',
      ordem: 1,
    ),
  ],
);

void main() {
  for (final comAcao in [true, false]) {
    final rotulo = comAcao ? 'com ação encolhe' : 'sem ação não anima';

    testWidgets('Aulas (admin): card $rotulo', (tester) async {
      _telaGrande(tester);
      await tester.pumpWidget(
        appDeTeste(
          TelaAulasAdmin(
            dia: DateTime(2026, 11, 29),
            estado: EstadoAulasAdmin.dados,
            aulas: const [_aula],
            onAbrirAula: comAcao ? (_) {} : null,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ItemCascata), findsOneWidget);
      await _pressionaEConfere(tester, find.text('Pilates'), anima: comAcao);
    });

    testWidgets('Seleção de pessoa: linha $rotulo', (tester) async {
      _telaGrande(tester);
      await tester.pumpWidget(
        appDeTeste(
          SelecaoPessoaAdminScreen(
            titulo: 'Aluno',
            hintBusca: 'Buscar',
            estado: EstadoSelecaoPessoaAdmin.dados,
            pessoas: const [PessoaAdminItem(id: 1, nome: 'Ana Lima')],
            onSelecionar: comAcao ? (_) {} : null,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _pressionaEConfere(tester, find.text('Ana Lima'), anima: comAcao);
    });

    testWidgets('Treinos livres: linha $rotulo', (tester) async {
      _telaGrande(tester);
      await tester.pumpWidget(
        appDeTeste(
          TreinosLivresAdminScreen(
            estado: EstadoTreinosLivresAdmin.dados,
            treinos: const [_treinoLivre],
            onAbrirTreino: comAcao ? (_) {} : null,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _pressionaEConfere(tester, find.text('Full body'), anima: comAcao);
    });

    testWidgets('Treinos personalizados: linha $rotulo', (tester) async {
      _telaGrande(tester);
      await tester.pumpWidget(
        appDeTeste(
          TreinosPersonalizadosAdminScreen(
            estado: EstadoTreinosPersonalizadosAdmin.dados,
            treinos: const [_personalizado],
            onAbrirTreino: comAcao ? (_) {} : null,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _pressionaEConfere(
        tester,
        find.text('Treino da Ana'),
        anima: comAcao,
      );
    });

    testWidgets('Detalhe do treino livre: exercício $rotulo', (tester) async {
      _telaGrande(tester);
      await tester.pumpWidget(
        appDeTeste(
          TreinoLivreDetalheAdminScreen(
            estado: EstadoTreinoLivreDetalheAdmin.dados,
            treino: _detalhe,
            onAbrirExercicio: comAcao ? (_) {} : null,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _pressionaEConfere(
        tester,
        find.text('Supino reto'),
        anima: comAcao,
      );
    });

    testWidgets('Montar treino livre: card do exercício $rotulo', (
      tester,
    ) async {
      _telaGrande(tester);
      await tester.pumpWidget(
        appDeTeste(
          MontarTreinoLivreAdminScreen(
            exerciciosIniciais: const [
              ExercicioTreinoLivreAdmin(
                id: '5',
                nome: 'Supino reto',
                series: 3,
                repeticoes: 10,
                carga: '20 kg',
              ),
            ],
            onEditarExercicio: comAcao ? (e) async => e : null,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _pressionaEConfere(
        tester,
        find.text('Supino reto'),
        anima: comAcao,
      );
    });
  }

  testWidgets('Biblioteca de exercícios: linha encolhe ao pressionar', (
    tester,
  ) async {
    _telaGrande(tester);
    await tester.pumpWidget(
      appDeTeste(
        BibliotecaExerciciosAdminScreen(
          estado: EstadoBibliotecaExerciciosAdmin.dados,
          exercicios: const [
            ExercicioBibliotecaAdminItem(
              id: 1,
              nome: 'Supino reto',
              dificuldade: 'iniciante',
            ),
          ],
          onSelecionarExercicio: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _pressionaEConfere(tester, find.text('Supino reto'), anima: true);
  });

  testWidgets('Usuários (admin): linha do usuário encolhe ao pressionar', (
    tester,
  ) async {
    _telaGrande(tester);
    await tester.pumpWidget(
      appDeTeste(
        TelaUsuariosAdmin(
          estado: EstadoUsuariosAdmin.dados,
          dados: const UsuariosAdminData(
            alunos: [UsuarioAdminData(id: 1, nome: 'Ana Lima', ativo: true)],
            professores: [],
          ),
          onAbrirAluno: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ItemCascata), findsOneWidget);
    await _pressionaEConfere(tester, find.text('Ana Lima'), anima: true);
  });
}
