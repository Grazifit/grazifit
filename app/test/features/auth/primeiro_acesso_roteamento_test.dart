import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/routing/app_router.dart';
import 'package:grazifit_app/features/agendamentos/screens/tela_agenda_aluno.dart';
import 'package:grazifit_app/features/auth/data/auth_repository.dart';
import 'package:grazifit_app/features/auth/state/auth_controller.dart';
import 'package:grazifit_app/features/pessoas/screens/boas_vindas_alunos.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared/dtos/auth_dto.dart';

const _idAluno = 7;

class _AuthFalso implements AuthRepository {
  _AuthFalso(this.primeiroAcesso);

  final bool primeiroAcesso;

  @override
  Future<LoginResponseDto> login({
    required String email,
    required String senha,
  }) async => LoginResponseDto(
    accessToken: 'token-de-teste',
    expiresIn: 3600,
    id: _idAluno,
    papel: 'aluno',
    nome: 'Ana Beatriz',
    primeiroAcesso: primeiroAcesso,
  );
}

/// Todas as requisições feitas pelos repositórios, respondidas com `{}`.
final List<http.Request> _enviadas = [];

void _ligarRepositorios() {
  _enviadas.clear();
  Repositorios.inicializar(
    ApiClient(
      baseUrl: 'http://api.teste',
      client: MockClient((request) async {
        _enviadas.add(request);
        return http.Response('{}', 200);
      }),
    ),
    idUsuario: () => _idAluno,
    aoSair: () {},
  );
}

Future<ProviderContainer> _entrarComo(WidgetTester tester, {required bool primeiroAcesso}) async {
  _ligarRepositorios();
  tester.view.physicalSize = const Size(430, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(_AuthFalso(primeiroAcesso)),
    ],
  );
  addTearDown(container.dispose);
  await container
      .read(authControllerProvider.notifier)
      .login('ana@exemplo.com', 'senha-de-teste');

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: Consumer(
        builder: (context, ref, _) => MaterialApp.router(
          routerConfig: ref.watch(routerProvider),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  return container;
}

Future<void> _assentar(WidgetTester tester) => tester.pumpAndSettle();

Future<void> _preencher(WidgetTester tester, String restricao, String observacoes) async {
  await tester.enterText(find.byType(TextField).at(0), restricao);
  await tester.enterText(find.byType(TextField).at(1), observacoes);
  await tester.pump();
}

/// POSTs que não são da agenda: a Agenda gera as recorrências do dia ao
/// carregar (`POST /aulas/gerar-recorrencias`), e isso não é registro de acesso.
Iterable<http.Request> _postsDoAcesso() => _enviadas.where(
  (r) => r.method == 'POST' && r.url.path != '/aulas/gerar-recorrencias',
);

void main() {
  testWidgets('rota direta exige concluir as boas-vindas da sessao', (tester) async {
    final container = await _entrarComo(tester, primeiroAcesso: true);
    container.read(routerProvider).go('/aluno');
    await tester.pumpAndSettle();

    expect(find.byType(TelaBoasVindasAluno), findsOneWidget);
    await tester.tap(find.text('Preencher depois'));
    await tester.pumpAndSettle();
    expect(find.byType(TelaAgendaAluno), findsOneWidget);
  });

  testWidgets('primeiro acesso do aluno abre as boas-vindas antes da Agenda', (
    tester,
  ) async {
    await _entrarComo(tester, primeiroAcesso: true);

    expect(find.byType(TelaBoasVindasAluno), findsOneWidget);
    expect(find.byType(TelaAgendaAluno), findsNothing);
  });

  testWidgets('login sem primeiro acesso abre a Agenda sem as boas-vindas', (
    tester,
  ) async {
    await _entrarComo(tester, primeiroAcesso: false);

    expect(find.byType(TelaBoasVindasAluno), findsNothing);
    expect(find.byType(TelaAgendaAluno), findsOneWidget);
  });

  testWidgets('Continuar envia a saúde ao PATCH do aluno e abre a Agenda', (
    tester,
  ) async {
    await _entrarComo(tester, primeiroAcesso: true);

    await _preencher(tester, '  Lesão no joelho ', 'Usa losartana');
    await tester.tap(find.text('Continuar'));
    await _assentar(tester);

    final patches = _enviadas.where((r) => r.method == 'PATCH').toList();
    expect(patches.length, 1);
    expect(patches.single.url.path, '/aluno/$_idAluno');
    expect(patches.single.body, contains('"restricao_medica":"Lesão no joelho"'));
    expect(patches.single.body, contains('"observacao_saude":"Usa losartana"'));
    expect(_postsDoAcesso(), isEmpty);
    expect(find.byType(TelaAgendaAluno), findsOneWidget);
    expect(find.byType(TelaBoasVindasAluno), findsNothing);
  });

  testWidgets('Preencher depois não registra o acesso e abre a Agenda', (
    tester,
  ) async {
    await _entrarComo(tester, primeiroAcesso: true);

    await tester.tap(find.text('Preencher depois'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(_enviadas.where((r) => r.method == 'PATCH'), isEmpty);
    expect(_postsDoAcesso(), isEmpty);
    expect(find.byType(TelaAgendaAluno), findsOneWidget);
  });
}
