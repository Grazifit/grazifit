// Telas de aluno e admin que montavam o próprio círculo de
// carregamento de CONTEÚDO passam a mostrar skeleton. Cada caso monta a tela
// parada no carregando e confere: skeleton presente e nenhum
// `CircularProgressIndicator` (os círculos de botão não aparecem aqui
// porque nenhum botão está em andamento).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/esqueleto_cards.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/features/agendamentos/data/agenda_repository.dart';
import 'package:grazifit_app/features/agendamentos/data/agendamento.dart';
import 'package:grazifit_app/features/agendamentos/data/aula.dart';
import 'package:grazifit_app/features/agendamentos/screens/tela_meus_agendamentos_aluno.dart';
import 'package:grazifit_app/features/aulas/data/aula_avulsa_admin_data.dart';
import 'package:grazifit_app/features/aulas/screens/tela_aulas_admin.dart';
import 'package:grazifit_app/features/avaliacoes/data/avaliacao_repository.dart';
import 'package:grazifit_app/features/avaliacoes/screens/tela_evolucao_aluno.dart';
import 'package:grazifit_app/features/cronogramas/screens/cronogramas_admin_screen.dart';
import 'package:grazifit_app/features/cronogramas/screens/gerar_aulas_admin_screen.dart';
import 'package:grazifit_app/features/cronogramas/state/geracao_aulas_admin_estado.dart';
import 'package:grazifit_app/features/exercicios/screens/biblioteca_exercicios_admin_screen.dart';
import 'package:grazifit_app/features/exercicios/screens/exercicio_detalhe_admin_screen.dart';
import 'package:grazifit_app/features/exercicios/state/biblioteca_exercicios_admin_state.dart';
import 'package:grazifit_app/features/inicio/screens/paginas_admin.dart';
import 'package:grazifit_app/features/inicio/screens/tela_inicio_admin.dart';
import 'package:grazifit_app/features/pessoas/data/aluno_cadastro.dart';
import 'package:grazifit_app/features/pessoas/data/aluno_repository.dart';
import 'package:grazifit_app/features/pessoas/data/professor_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/criar_cadastro_aluno.dart';
import 'package:grazifit_app/features/pessoas/screens/editar_professor_admin_screen.dart';
import 'package:grazifit_app/features/pessoas/screens/painel_inativos_admin_screen.dart';
import 'package:grazifit_app/features/pessoas/screens/tela_usuarios_admin.dart';
import 'package:grazifit_app/features/treinos/data/treino_detalhe.dart';
import 'package:grazifit_app/features/treinos/data/treino_resumo.dart';
import 'package:grazifit_app/features/treinos/data/treinos_professor_repository.dart';
import 'package:grazifit_app/features/treinos/data/treinos_repository.dart';
import 'package:grazifit_app/features/treinos/screens/selecao_pessoa_admin_screen.dart';
import 'package:grazifit_app/features/treinos/screens/tela_detalhe_treino_aluno.dart';
import 'package:grazifit_app/features/treinos/screens/treino_livre_detalhe_admin_screen.dart';
import 'package:grazifit_app/features/treinos/screens/treinos_livres_admin_screen.dart';
import 'package:grazifit_app/features/treinos/screens/treinos_personalizados_admin_screen.dart';
import 'package:grazifit_app/features/treinos/state/treinos_livres_admin_state.dart';
import 'package:grazifit_app/features/treinos/state/treinos_personalizados_admin_state.dart';
import 'package:grazifit_app/features/vinculos/data/vinculos_repository.dart';
import 'package:grazifit_app/features/vinculos/screens/vinculos_admin_screen.dart';
import 'package:grazifit_app/features/vinculos/state/vinculos_providers.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared/dtos/vinculo_dto.dart';

import '../helpers/animacoes.dart';

// Repositórios que nunca respondem: a tela fica no carregando.

class _AgendaPendente implements AgendaRepository {
  @override
  Future<List<Aula>> buscarAulas({required DateTime data, String? categoria}) =>
      Completer<List<Aula>>().future;

  @override
  Future<void> agendarAula(int idAula) async {}

  @override
  Future<List<Agendamento>> buscarMeusAgendamentos({
    required PeriodoAgendamento periodo,
  }) => Completer<List<Agendamento>>().future;

  @override
  Future<void> cancelarAgendamento(int idAgendamento) async {}
}

class _TreinosPendente implements TreinosRepository {
  @override
  Future<TreinosDoAluno> buscarTreinos() => Completer<TreinosDoAluno>().future;

  @override
  Future<TreinoDetalhe> buscarTreino(String id) =>
      Completer<TreinoDetalhe>().future;

  @override
  Future<void> confirmarExecucao(String treinoId) async {}

  @override
  Future<HistoricoAluno> buscarHistorico() =>
      Completer<HistoricoAluno>().future;
}

class _AlunoPendente extends AlunoRepository {
  _AlunoPendente() : super(ApiClient());

  @override
  Future<AlunoCadastro> buscar(int idAluno) =>
      Completer<AlunoCadastro>().future;
}

class _ProfessorPendente extends ProfessorRepository {
  _ProfessorPendente() : super(ApiClient());

  @override
  Future<Professor> buscar(int idProfessor) => Completer<Professor>().future;
}

class _VinculosPendente implements VinculosRepository {
  @override
  Future<PaginaVinculos<VinculoDto>> listar({
    StatusVinculo? status,
    String busca = '',
    int limit = 20,
    int offset = 0,
  }) => Completer<PaginaVinculos<VinculoDto>>().future;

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

Future<void> _confereSkeleton(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  expect(find.byType(Esqueleto), findsWidgets);
  expect(find.byType(CircularProgressIndicator), findsNothing);
}

void main() {
  final casos = <String, (Widget, List<Override>)>{
    // Aluno
    'Meus agendamentos (tela_meus_agendamentos_aluno)': (
      TelaMeusAgendamentosAluno(repository: _AgendaPendente()),
      const [],
    ),
    'Evolução: gráfico (tela_evolucao_aluno)': (
      const TelaEvolucaoAluno(),
      [
        historicoAvaliacoesProvider.overrideWith(
          (ref) => Completer<List<MedidaAvaliacao>>().future,
        ),
      ],
    ),
    'Detalhe do treino (tela_detalhe_treino_aluno)': (
      TelaDetalheTreinoAluno(
        treinoId: '1',
        nome: 'Treino A',
        repository: _TreinosPendente(),
      ),
      const [],
    ),
    // Admin
    'Aulas (tela_aulas_admin)': (
      TelaAulasAdmin(
        dia: DateTime(2026, 11, 29),
        estado: EstadoAulasAdmin.carregando,
      ),
      const [],
    ),
    'Cronogramas (cronogramas_admin_screen)': (
      const CronogramasAdminScreen(estado: EstadoCronogramasAdmin.carregando),
      const [],
    ),
    'Gerar aulas: prévia (gerar_aulas_admin_screen)': (
      const GerarAulasAdminScreen(
        estado: EstadoGeracaoAulasAdmin.carregandoPrevia,
      ),
      const [],
    ),
    'Biblioteca de exercícios (biblioteca_exercicios_admin_screen)': (
      const BibliotecaExerciciosAdminScreen(
        estado: EstadoBibliotecaExerciciosAdmin.carregando,
      ),
      const [],
    ),
    'Detalhe do exercício (exercicio_detalhe_admin_screen)': (
      const ExercicioDetalheAdminScreen(),
      const [],
    ),
    'Início (tela_inicio_admin)': (
      const TelaInicioAdmin(estado: EstadoInicioAdmin.carregando),
      const [],
    ),
    'Cadastro de aluno em edição (criar_cadastro_aluno)': (
      const CriarCadastroAlunoScreen(idAluno: 1),
      [alunoRepositoryProvider.overrideWithValue(_AlunoPendente())],
    ),
    'Edição de professor (editar_professor_admin_screen)': (
      const EditarProfessorAdminScreen(idProfessor: 1),
      [professorRepositoryProvider.overrideWithValue(_ProfessorPendente())],
    ),
    'Painel de inativos (painel_inativos_admin_screen)': (
      const PainelInativosAdminScreen(
        estado: EstadoPainelInativosAdmin.carregando,
      ),
      const [],
    ),
    'Usuários (tela_usuarios_admin)': (
      const TelaUsuariosAdmin(estado: EstadoUsuariosAdmin.carregando),
      const [],
    ),
    'Seleção de pessoa (selecao_pessoa_admin_screen)': (
      const SelecaoPessoaAdminScreen(
        titulo: 'Aluno',
        hintBusca: 'Buscar',
        estado: EstadoSelecaoPessoaAdmin.carregando,
      ),
      const [],
    ),
    'Detalhe do treino livre (treino_livre_detalhe_admin_screen)': (
      const TreinoLivreDetalheAdminScreen(),
      const [],
    ),
    'Treinos livres (treinos_livres_admin_screen)': (
      const TreinosLivresAdminScreen(
        estado: EstadoTreinosLivresAdmin.carregando,
      ),
      const [],
    ),
    'Treinos personalizados (treinos_personalizados_admin_screen)': (
      const TreinosPersonalizadosAdminScreen(
        estado: EstadoTreinosPersonalizadosAdmin.carregando,
      ),
      const [],
    ),
    'Vínculos (vinculos_admin_screen)': (
      const VinculosAdminScreen(),
      [vinculosRepositoryProvider.overrideWithValue(_VinculosPendente())],
    ),
  };

  group('carregando mostra skeleton, sem círculo', () {
    for (final caso in casos.entries) {
      testWidgets(caso.key, (tester) async {
        _telaGrande(tester);
        await tester.pumpWidget(_app(caso.value.$1, overrides: caso.value.$2));
        await _confereSkeleton(tester);
      });
    }

    // paginas_admin.dart: as telas de cronograma (novo e edição) são
    // privadas; chega-se a elas pela lista de cronogramas.
    testWidgets('Novo cronograma (paginas_admin.dart)', (tester) async {
      _telaGrande(tester);
      final api = ApiClient(
        baseUrl: 'https://example.test',
        client: MockClient((_) async => http.Response('{}', 500)),
      );
      await tester.pumpWidget(
        _app(
          const PaginaCronogramasAdmin(),
          overrides: [
            apiClientProvider.overrideWithValue(api),
            professoresAulaAvulsaProvider.overrideWith(
              (ref) => Completer<List<ProfessorAulaAvulsaOpcao>>().future,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Novo cronograma'));
      await tester.pumpAndSettle();

      expect(find.text('Novo cronograma'), findsWidgets);
      await _confereSkeleton(tester);
    });

    testWidgets('Editar cronograma (paginas_admin.dart)', (tester) async {
      _telaGrande(tester);
      final detalhe = Completer<http.Response>();
      final api = ApiClient(
        baseUrl: 'https://example.test',
        client: MockClient((pedido) {
          if (pedido.url.path == '/cronogramas') {
            return Future.value(
              http.Response(
                '{"itens":[{"id_cronograma":7,"categoria":"pilates",'
                '"hora_inicio":"07:00","hora_fim":"08:00"}],"total":1}',
                200,
              ),
            );
          }
          return detalhe.future;
        }),
      );
      await tester.pumpWidget(
        _app(
          const PaginaCronogramasAdmin(),
          overrides: [apiClientProvider.overrideWithValue(api)],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilates'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Editar cronograma'), findsOneWidget);
      await _confereSkeleton(tester);

      // Libera a requisição pendente (sem timer sobrando no fim do teste).
      detalhe.complete(http.Response('{}', 500));
      await tester.pumpAndSettle();
    });
  });

  // Nestas telas o pai já tem o recuo de 16 px: o card do skeleton tem a
  // mesma largura e o mesmo alinhamento dos cards reais (sem recuo dobrado).
  group('Skeleton genérico sem recuo dobrado', () {
    const telasComRecuoNoPai = [
      'Meus agendamentos (tela_meus_agendamentos_aluno)',
      'Aulas (tela_aulas_admin)',
      'Biblioteca de exercícios (biblioteca_exercicios_admin_screen)',
      'Usuários (tela_usuarios_admin)',
      'Seleção de pessoa (selecao_pessoa_admin_screen)',
      'Treinos livres (treinos_livres_admin_screen)',
      'Treinos personalizados (treinos_personalizados_admin_screen)',
    ];
    for (final nome in telasComRecuoNoPai) {
      testWidgets(nome, (tester) async {
        _telaGrande(tester);
        final (tela, overrides) = casos[nome]!;
        await tester.pumpWidget(_app(tela, overrides: overrides));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final card = tester.getRect(find.byType(EsqueletoCard).first);
        expect(card.left, 16);
        expect(card.width, 430 - 32);
      });
    }
  });
}
