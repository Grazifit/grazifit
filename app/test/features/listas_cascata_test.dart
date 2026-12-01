// Listas que entram em cascata: com os dados carregados, cada tela monta os
// itens dentro de `EntradaCascata`/`ItemCascata`. Se a ligação sair de alguma
// tela, o caso dela falha. Também confere que digitar nas buscas locais não
// reinicia a cascata (a lista não some e volta a cada tecla).

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/entrada_cascata.dart';
import 'package:grazifit_app/features/agendamentos/data/agenda_repository.dart';
import 'package:grazifit_app/features/agendamentos/data/agendamento.dart';
import 'package:grazifit_app/features/agendamentos/data/aula.dart';
import 'package:grazifit_app/features/agendamentos/screens/tela_meus_agendamentos_aluno.dart';
import 'package:grazifit_app/features/cronogramas/data/cronogramas_admin_data.dart';
import 'package:grazifit_app/features/cronogramas/screens/cronogramas_admin_screen.dart';
import 'package:grazifit_app/features/exercicios/screens/biblioteca_exercicios_admin_screen.dart';
import 'package:grazifit_app/features/exercicios/state/biblioteca_exercicios_admin_state.dart';
import 'package:grazifit_app/features/pessoas/data/inativos_admin_data.dart';
import 'package:grazifit_app/features/pessoas/data/usuarios_admin_data.dart';
import 'package:grazifit_app/features/pessoas/screens/painel_inativos_admin_screen.dart';
import 'package:grazifit_app/features/pessoas/screens/tela_usuarios_admin.dart';
import 'package:grazifit_app/features/treinos/data/treino_detalhe.dart';
import 'package:grazifit_app/features/treinos/data/treino_resumo.dart';
import 'package:grazifit_app/features/treinos/data/treinos_professor_repository.dart';
import 'package:grazifit_app/features/treinos/data/treinos_repository.dart';
import 'package:grazifit_app/features/treinos/screens/selecao_pessoa_admin_screen.dart';
import 'package:grazifit_app/features/treinos/screens/tela_detalhe_treino_aluno.dart';
import 'package:grazifit_app/features/treinos/screens/tela_historico_treinos_aluno.dart';
import 'package:grazifit_app/features/treinos/screens/treinos_livres_admin_screen.dart';
import 'package:grazifit_app/features/treinos/screens/treinos_personalizados_admin_screen.dart';
import 'package:grazifit_app/features/treinos/state/treinos_livres_admin_state.dart';
import 'package:grazifit_app/features/treinos/state/treinos_personalizados_admin_state.dart';
import 'package:grazifit_app/features/treinos/state/treinos_providers.dart';
import 'package:grazifit_app/features/vinculos/data/vinculos_repository.dart';
import 'package:grazifit_app/features/vinculos/screens/vinculos_admin_screen.dart';
import 'package:grazifit_app/features/vinculos/state/vinculos_providers.dart';
import 'package:shared/dtos/vinculo_dto.dart';

import '../helpers/animacoes.dart';
import 'vinculos/vinculos_repository_test.dart' show vinculoJson;

class _Agenda implements AgendaRepository {
  @override
  Future<List<Aula>> buscarAulas({
    required DateTime data,
    String? categoria,
  }) async => const [];

  @override
  Future<void> agendarAula(int idAula) async {}

  @override
  Future<List<Agendamento>> buscarMeusAgendamentos({
    required PeriodoAgendamento periodo,
  }) async => periodo == PeriodoAgendamento.futuro
      ? [
          Agendamento(
            id: 1,
            idAula: 101,
            status: 'agendado',
            dataAula: '2026-12-02',
            horarioInicio: '07:00',
            horarioFim: '08:00',
            categoria: 'pilates',
            tipo: 'coletiva',
            professor: 'Carla Dias',
            vagasMaxima: 8,
          ),
        ]
      : const [];

  @override
  Future<void> cancelarAgendamento(int idAgendamento) async {}
}

class _Treinos implements TreinosRepository {
  @override
  Future<TreinosDoAluno> buscarTreinos() => throw UnimplementedError();

  @override
  Future<TreinoDetalhe> buscarTreino(String id) async => const TreinoDetalhe(
    id: '1',
    nome: 'Treino A',
    objetivo: 'Força',
    professor: 'Carla',
    exercicios: [
      ExercicioTreino(id: '1', nome: 'Supino reto', series: 3, repeticoes: 10),
      ExercicioTreino(id: '2', nome: 'Remada', series: 3, repeticoes: 12),
    ],
  );

  @override
  Future<void> confirmarExecucao(String treinoId) async {}

  @override
  Future<HistoricoAluno> buscarHistorico() => throw UnimplementedError();
}

class _Vinculos implements VinculosRepository {
  @override
  Future<PaginaVinculos<VinculoDto>> listar({
    StatusVinculo? status,
    String busca = '',
    int limit = 20,
    int offset = 0,
  }) async => PaginaVinculos(
    itens: [VinculoDto.fromJson(vinculoJson(7, 'Ana Lima', idAluno: 107))],
    total: 1,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _app(Widget home, {List<Override> overrides = const []}) =>
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => SemAnimacoes(child: child!),
        home: home,
      ),
    );

void _telaGrande(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Opacidade do `ItemCascata` que envolve o texto [texto].
double _opacidade(WidgetTester tester, String texto) {
  final item = find.ancestor(
    of: find.text(texto),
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
  final casos = <String, (Widget, List<Override>, String)>{
    'Meus agendamentos (aluno)': (
      TelaMeusAgendamentosAluno(
        repository: _Agenda(),
        agora: () => DateTime(2026, 11, 29, 10),
      ),
      const [],
      'Próximos',
    ),
    'Detalhe do treino (aluno)': (
      TelaDetalheTreinoAluno(
        treinoId: '1',
        nome: 'Treino A',
        repository: _Treinos(),
      ),
      const [],
      'Supino reto',
    ),
    'Histórico de treinos (aluno)': (
      const TelaHistoricoTreinosAluno(),
      [
        historicoTreinosAlunoProvider.overrideWith(
          (ref) async => const HistoricoAluno(
            total: 1,
            execucoes: [
              ExecucaoTreino(
                treino: 'Treino A',
                data: '2026-11-20',
                concluido: true,
              ),
            ],
          ),
        ),
      ],
      'Treino A',
    ),
    'Cronogramas (admin)': (
      const CronogramasAdminScreen(
        estado: EstadoCronogramasAdmin.dados,
        dados: CronogramasAdminData(
          totalAtivos: 1,
          itens: [
            CronogramaResumoAdmin(id: 1, nome: 'Pilates', resumo: 'Seg e Qua'),
          ],
        ),
      ),
      const [],
      'Pilates',
    ),
    'Biblioteca de exercícios (admin)': (
      const BibliotecaExerciciosAdminScreen(
        estado: EstadoBibliotecaExerciciosAdmin.dados,
        exercicios: [
          ExercicioBibliotecaAdminItem(
            id: 1,
            nome: 'Supino reto',
            dificuldade: 'iniciante',
          ),
        ],
      ),
      const [],
      'Supino reto',
    ),
    'Painel de inativos (admin)': (
      const PainelInativosAdminScreen(
        estado: EstadoPainelInativosAdmin.dados,
        dados: InativosAdminData(
          alunos: [
            PessoaInativaAdminData(id: 1, nome: 'Ana Lima', diasSemAcesso: 40),
          ],
          professores: [],
        ),
      ),
      const [],
      'Ana Lima',
    ),
    'Treinos livres (admin)': (
      const TreinosLivresAdminScreen(
        estado: EstadoTreinosLivresAdmin.dados,
        treinos: [
          TreinoLivreAdminItem(id: 1, nome: 'Full body', tipo: 'forca'),
        ],
      ),
      const [],
      'Full body',
    ),
    'Treinos personalizados (admin)': (
      const TreinosPersonalizadosAdminScreen(
        estado: EstadoTreinosPersonalizadosAdmin.dados,
        treinos: [
          TreinoPersonalizadoAdminItem(
            id: 2,
            nome: 'Treino da Ana',
            tipo: 'forca',
            alunoNome: 'Ana',
            professorNome: 'Carla',
          ),
        ],
      ),
      const [],
      'Treino da Ana',
    ),
    'Vínculos (admin)': (
      const VinculosAdminScreen(),
      [vinculosRepositoryProvider.overrideWithValue(_Vinculos())],
      'Ana Lima',
    ),
  };

  group('Com dados, a lista entra em cascata', () {
    for (final caso in casos.entries) {
      testWidgets(caso.key, (tester) async {
        _telaGrande(tester);
        final (tela, overrides, texto) = caso.value;
        await tester.pumpWidget(_app(tela, overrides: overrides));
        await tester.pumpAndSettle();

        expect(find.byType(EntradaCascata), findsWidgets);
        expect(
          find.ancestor(
            of: find.textContaining(texto).first,
            matching: find.byType(ItemCascata),
          ),
          findsOneWidget,
          reason: '"$texto" deve estar dentro de um ItemCascata',
        );
        expect(
          find.ancestor(
            of: find.byType(ItemCascata).first,
            matching: find.byType(EntradaCascata),
          ),
          findsOneWidget,
        );
      });
    }
  });

  group('Digitar na busca local não reinicia a cascata', () {
    testWidgets('Usuários (admin)', (tester) async {
      _telaGrande(tester);
      await tester.pumpWidget(
        appDeTeste(
          const TelaUsuariosAdmin(
            estado: EstadoUsuariosAdmin.dados,
            dados: UsuariosAdminData(
              alunos: [
                UsuarioAdminData(id: 1, nome: 'Ana Lima', ativo: true),
                UsuarioAdminData(id: 2, nome: 'Bruno Reis', ativo: true),
              ],
              professores: [],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_opacidade(tester, 'Ana Lima'), 1);

      await tester.enterText(find.byType(TextField).first, 'a');
      await tester.pump();
      expect(_opacidade(tester, 'Ana Lima'), 1);
      await tester.pump(const Duration(milliseconds: 50));
      expect(_opacidade(tester, 'Ana Lima'), 1);

      await tester.enterText(find.byType(TextField).first, 'an');
      await tester.pump();
      expect(_opacidade(tester, 'Ana Lima'), 1);
      await tester.pumpAndSettle();
    });

    testWidgets('Seleção de pessoa (admin)', (tester) async {
      _telaGrande(tester);
      await tester.pumpWidget(
        appDeTeste(
          const SelecaoPessoaAdminScreen(
            titulo: 'Aluno',
            hintBusca: 'Buscar',
            estado: EstadoSelecaoPessoaAdmin.dados,
            pessoas: [
              PessoaAdminItem(id: 1, nome: 'Ana Lima'),
              PessoaAdminItem(id: 2, nome: 'Bruno Reis'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_opacidade(tester, 'Ana Lima'), 1);

      await tester.enterText(find.byType(TextField).first, 'a');
      await tester.pump();
      expect(_opacidade(tester, 'Ana Lima'), 1);
      await tester.pump(const Duration(milliseconds: 50));
      expect(_opacidade(tester, 'Ana Lima'), 1);
      await tester.pumpAndSettle();
    });
  });
}
