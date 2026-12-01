import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/routing/app_router.dart';
import 'package:grazifit_app/core/routing/professor_shell_screen.dart';
import 'package:grazifit_app/features/auth/data/auth_repository.dart';
import 'package:grazifit_app/features/auth/state/auth_controller.dart';
import 'package:grazifit_app/features/inicio/screens/paginas_admin.dart';
import 'package:grazifit_app/features/treinos/screens/montar_treino_screen.dart';
import 'package:grazifit_app/features/avaliacoes/screens/avaliacao_fisica_professor_screen.dart';
import 'package:grazifit_app/features/cronogramas/screens/cronogramas_admin_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared/dtos/auth_dto.dart';

class AuthTeste implements AuthRepository {
  const AuthTeste(this.papel, {this.primeiroAcesso = false});
  final String papel;
  final bool primeiroAcesso;

  @override
  Future<LoginResponseDto> login({
    required String email,
    required String senha,
  }) async => LoginResponseDto(
    accessToken: 'teste',
    expiresIn: 3600,
    id: 7,
    papel: papel,
    nome: 'Ana',
    primeiroAcesso: primeiroAcesso,
  );
}

http.Response resposta(Object corpo, [int status = 200]) =>
    http.Response(jsonEncode(corpo), status);

Future<void> avancar(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<ProviderContainer> abrir(
  WidgetTester tester,
  ApiClient api,
  Widget Function(ProviderContainer) tela, {
  AuthTeste? auth,
}) async {
  tester.view.physicalSize = const Size(430, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  Repositorios.inicializar(api, idUsuario: () => 7, aoSair: () {});
  final container = ProviderContainer(
    overrides: [
      apiClientProvider.overrideWithValue(api),
      if (auth != null) authRepositoryProvider.overrideWithValue(auth),
    ],
  );
  addTearDown(container.dispose);
  if (auth != null) {
    await container
        .read(authControllerProvider.notifier)
        .login('ana@example.test', 'senha');
  }
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: tela(container)),
  );
  await avancar(tester);
  return container;
}

void main() {
  testWidgets('professor consulta e monta treinos pelo detalhe do aluno', (
    tester,
  ) async {
    Map<String, dynamic>? treinoSalvo;
    final api = ApiClient(
      baseUrl: 'http://api.teste',
      client: MockClient((req) async {
        if (req.method == 'POST' && req.url.path == '/treinos') {
          treinoSalvo = jsonDecode(req.body) as Map<String, dynamic>;
          return resposta({}, 201);
        }
        return switch (req.url.path) {
          '/vinculos' => resposta({
            'total': 1,
            'itens': [
              {
                'id_vinculo': 9,
                'id_professor': 7,
                'professor_nome': 'Ana',
                'id_aluno': 8,
                'aluno_nome': 'Bruno Teste',
                'data_inicio': '2026-11-01',
                'status': true,
              },
            ],
          }),
          '/vinculos/alunos/8' => resposta({
            'id_aluno': 8,
            'nome': 'Bruno Teste',
            'vinculo_desde': '2026-11-01',
          }),
          '/treinos/historico'
              when req.url.queryParameters['id_aluno'] == '8' =>
            resposta({
              'total': 1,
              'itens': [
                {
                  'id_treino': 16,
                  'treino_nome': 'Treino A',
                  'data_execucao': '2026-12-01',
                  'status': true,
                },
              ],
            }),
          '/treinos' when req.url.queryParameters['id_aluno'] == '8' =>
            resposta({
              'total': 1,
              'itens': [
                {'id_treino': 16, 'nome': 'Treino A'},
              ],
            }),
          '/exercicio' => resposta({
            'total': 1,
            'itens': [
              {
                'id_exercicio': 5,
                'nome': 'Esteira',
                'tipo': 'cardio',
                'dificuldade': 'iniciante',
              },
            ],
          }),
          _ => resposta({'total': 0, 'itens': []}),
        };
      }),
    );
    await abrir(
      tester,
      api,
      (_) => const MaterialApp(home: ProfessorShellScreen()),
      auth: const AuthTeste('professor'),
    );
    await tester.tap(find.text('Alunos').last);
    await avancar(tester);
    await tester.tap(find.text('Bruno Teste'));
    await avancar(tester);
    await tester.tap(find.text('Treinos do aluno'));
    await avancar(tester);
    expect(find.text('Treino A'), findsOneWidget);
    await tester.tap(find.text('Montar novo treino'));
    await avancar(tester);
    expect(find.byType(MontarTreinoScreen), findsOneWidget);
    await tester.tap(find.text('Adicionar exercício'));
    await avancar(tester);
    await tester.tap(find.text('Esteira'));
    await avancar(tester);
    await tester.enterText(find.byType(TextFormField).first, '20');
    await tester.tap(find.text('Adicionar ao treino'));
    await avancar(tester);
    await tester.enterText(
      find.byType(TextFormField).first,
      'Treino personalizado',
    );
    await tester.tap(find.text('Salvar treino'));
    await avancar(tester);
    expect(treinoSalvo, {
      'nome': 'Treino personalizado',
      'tipo': 'forca',
      'id_aluno': 8,
      'exercicios': [
        {'id_exercicio': 5, 'duracao_minutos': 20},
      ],
    });
    await tester.tap(find.byIcon(Icons.chevron_left));
    await avancar(tester);
    await tester.tap(find.text('Histórico de treinos'));
    await avancar(tester);
    expect(find.text('1 execuções nos últimos 30 dias'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 31));
  });

  testWidgets('voltar durante cadastro espera o salvamento do exercicio', (
    tester,
  ) async {
    final pendencia = Completer<http.Response>();
    final api = ApiClient(
      baseUrl: 'http://api.teste',
      client: MockClient((req) {
        if (req.method == 'POST' && req.url.path == '/exercicio') {
          return pendencia.future;
        }
        return Future.value(resposta({'total': 0, 'itens': []}));
      }),
    );
    await abrir(
      tester,
      api,
      (_) => const MaterialApp(home: PaginaBibliotecaExerciciosAdmin()),
    );
    await tester.tap(find.byType(FloatingActionButton));
    await avancar(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'Remada');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Puxe o cabo devagar.',
    );
    await tester.tap(find.text('Salvar exercício'));
    await avancar(tester);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await avancar(tester);
    expect(find.byType(PaginaNovoExercicioAdmin), findsOneWidget);
    pendencia.complete(resposta({}, 201));
    await avancar(tester);
    expect(find.byType(PaginaNovoExercicioAdmin), findsNothing);
    expect(find.text('Exercício cadastrado.'), findsOneWidget);
  });

  testWidgets('admin abre a avaliação do aluno pelo cadastro', (tester) async {
    const aluno = {
      'id_aluno': 7,
      'nome': 'Ana Souza',
      'email': 'ana@example.test',
      'telefone': '45999990000',
      'status': true,
      'cpf': '52998224725',
      'data_nascimento': '1995-03-20',
    };
    final api = ApiClient(
      baseUrl: 'http://api.teste',
      client: MockClient((req) async {
        return switch (req.url.path) {
          '/aluno' => resposta({
            'total': 1,
            'itens': [aluno],
          }),
          '/aluno/7' => resposta(aluno),
          _ => resposta({'total': 0, 'itens': []}),
        };
      }),
    );
    await abrir(
      tester,
      api,
      (_) => const MaterialApp(home: PaginaUsuariosAdmin()),
    );
    await tester.tap(find.text('Ana Souza'));
    await avancar(tester);
    await tester.scrollUntilVisible(
      find.text('Avaliação física'),
      350,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.descendant(
        of: find
            .ancestor(
              of: find.text('Avaliação física'),
              matching: find.byType(Row),
            )
            .first,
        matching: find.widgetWithText(TextButton, 'Abrir'),
      ),
    );
    await tester.tap(
      find.descendant(
        of: find
            .ancestor(
              of: find.text('Avaliação física'),
              matching: find.byType(Row),
            )
            .first,
        matching: find.widgetWithText(TextButton, 'Abrir'),
      ),
    );
    await avancar(tester);
    expect(find.byType(AvaliacaoFisicaProfessorScreen), findsOneWidget);
    expect(find.text('Ana Souza'), findsOneWidget);
    expect(
      tester
          .widget<AvaliacaoFisicaProfessorScreen>(
            find.byType(AvaliacaoFisicaProfessorScreen),
          )
          .idAluno,
      7,
    );
  });

  testWidgets('rota de cronogramas retorna ao destino após login de admin', (
    tester,
  ) async {
    final api = ApiClient(
      baseUrl: 'http://api.teste',
      client: MockClient(
        (req) async => resposta({
          'total': 1,
          'itens': [
            {
              'id_cronograma': 4,
              'categoria': 'pilates',
              'hora_inicio': '10:00',
              'hora_fim': '11:00',
            },
          ],
        }),
      ),
    );
    final ref = await abrir(
      tester,
      api,
      (ref) => MaterialApp.router(routerConfig: ref.read(routerProvider)),
      auth: const AuthTeste('admin'),
    );
    ref.read(authControllerProvider.notifier).encerrarSessao();
    await avancar(tester);
    ref.read(routerProvider).go('/admin/cronogramas');
    await avancar(tester);
    expect(find.byType(CronogramasAdminScreen), findsNothing);
    await ref
        .read(authControllerProvider.notifier)
        .login('admin@example.test', 'senha');
    await avancar(tester);
    expect(find.byType(CronogramasAdminScreen), findsOneWidget);
    expect(find.text('Pilates'), findsOneWidget);
  });
}
