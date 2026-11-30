import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/design_system/components/dialogo_confirmacao.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/core/state/estado_async.dart';
import 'package:grazifit_app/features/auth/state/auth_controller.dart';
import 'package:grazifit_app/features/auth/state/auth_state.dart';
import 'package:grazifit_app/features/aulas/screens/detalhe_aula_screen.dart';
import 'package:grazifit_app/features/aulas/widgets/cartao_aula.dart';
import 'package:shared/dtos/auth_dto.dart';

import 'repositorio_aulas_professor_falso.dart';

class _AuthFalsa extends AuthController {
  _AuthFalsa(this.papel);

  final String papel;

  @override
  AuthState build() => AuthState(
    status: AuthStatus.autenticado,
    sessao: LoginResponseDto(
      accessToken: 'token-teste',
      expiresIn: 3600,
      id: 1,
      papel: papel,
      nome: 'Teste',
    ),
  );
}

Widget _app(Widget home, {String papel = 'professor'}) => ProviderScope(
  overrides: [authControllerProvider.overrideWith(() => _AuthFalsa(papel))],
  child: MaterialApp(
    locale: const Locale('pt', 'BR'),
    supportedLocales: const [Locale('pt', 'BR'), Locale('en', 'US')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: home,
  ),
);

void _telaDeCelular(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  late RepositorioAulasFalso repo;

  setUp(() {
    repo = RepositorioAulasFalso();
    Repositorios.aulasProfessor = repo;
  });

  testWidgets('lista os alunos agendados com a situação de cada um', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.aulaDetalhe = detalheDeTeste(
      alunos: [
        alunoDeTeste(10, 'Ana Lima'),
        alunoDeTeste(11, 'Bruno Melo', status: 'presente'),
      ],
    );
    await tester.pumpWidget(_app(const DetalheAulaScreen(idAula: 5)));
    await tester.pumpAndSettle();

    expect(find.text('Alunos agendados (2)'), findsOneWidget);
    expect(find.text('Ana Lima'), findsOneWidget);
    expect(find.text('Agendado'), findsOneWidget);
    expect(find.text('Presente'), findsOneWidget);
    expect(repo.chamadas, ['detalhe']);
  });

  testWidgets('admin vê o botão chamada no detalhe da aula', (tester) async {
    _telaDeCelular(tester);
    repo.aulaDetalhe = detalheDeTeste(alunos: [alunoDeTeste(10, 'Ana Lima')]);
    await tester.pumpWidget(
      _app(const DetalheAulaScreen(idAula: 5), papel: 'admin'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fazer chamada'), findsOneWidget);
  });

  testWidgets('aluno não vê o botão chamada no detalhe da aula', (tester) async {
    _telaDeCelular(tester);
    repo.aulaDetalhe = detalheDeTeste(alunos: [alunoDeTeste(10, 'Ana Lima')]);
    await tester.pumpWidget(
      _app(const DetalheAulaScreen(idAula: 5), papel: 'aluno'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fazer chamada'), findsNothing);
    expect(find.text('Cancelar esta aula'), findsOneWidget);
  });

  testWidgets('diálogo de cancelar mostra o título, o texto e as ações do desenho', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.aulaDetalhe = detalheDeTeste(
      alunos: [
        alunoDeTeste(10, 'Ana Lima'),
        alunoDeTeste(11, 'Bruno Melo'),
        alunoDeTeste(12, 'Carla Dias'),
      ],
    );
    await tester.pumpWidget(_app(const DetalheAulaScreen(idAula: 5)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancelar esta aula'));
    await tester.pumpAndSettle();

    expect(find.text('Cancelar aula?'), findsOneWidget);
    expect(
      find.text(
        '3 alunos estão agendados. Os agendamentos são cancelados junto e cada aluno recebe o aviso.',
      ),
      findsOneWidget,
    );
    expect(find.text('Voltar'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Cancelar aula'), findsOneWidget);
  });

  testWidgets('cancelar aula pede confirmação e mostra a aula como cancelada', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.aulaDetalhe = detalheDeTeste(alunos: [alunoDeTeste(10, 'Ana Lima')]);
    await tester.pumpWidget(_app(const DetalheAulaScreen(idAula: 5)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancelar esta aula'));
    await tester.pumpAndSettle();

    expect(find.byKey(chaveDialogoConfirmacao), findsOneWidget);
    expect(find.text('Cancelar aula?'), findsOneWidget);
    expect(repo.chamadas, ['detalhe']);

    await tester.tap(find.widgetWithText(FilledButton, 'Cancelar aula'));
    await tester.pumpAndSettle();

    expect(repo.chamadas.where((c) => c == 'cancelar').length, 1);
    expect(find.textContaining('Aula cancelada por você em'), findsOneWidget);
    expect(find.text('Cancelada'), findsOneWidget);
    expect(find.text('Cancelado'), findsOneWidget);
    expect(find.text('Cancelar esta aula'), findsNothing);
    expect(find.text('Fazer chamada'), findsNothing);
  });

  testWidgets('voltar no diálogo de cancelamento não cancela a aula', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.aulaDetalhe = detalheDeTeste(alunos: [alunoDeTeste(10, 'Ana Lima')]);
    await tester.pumpWidget(_app(const DetalheAulaScreen(idAula: 5)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancelar esta aula'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voltar'));
    await tester.pumpAndSettle();

    expect(repo.chamadas.contains('cancelar'), isFalse);
    expect(find.text('Cancelar esta aula'), findsOneWidget);
    expect(find.text('Cancelada'), findsNothing);
  });

  testWidgets('dois toques no cancelamento geram uma única chamada', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.aulaDetalhe = detalheDeTeste(alunos: [alunoDeTeste(10, 'Ana Lima')]);
    repo.travaCancelar = Completer<void>();
    await tester.pumpWidget(_app(const DetalheAulaScreen(idAula: 5)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancelar esta aula'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cancelar aula'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar esta aula'));
    await tester.pumpAndSettle();

    expect(find.byKey(chaveDialogoConfirmacao), findsNothing);
    final botao = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Cancelar esta aula'),
    );
    expect(botao.onPressed, isNull);

    repo.travaCancelar!.complete();
    await tester.pumpAndSettle();

    expect(repo.chamadas.where((c) => c == 'cancelar').length, 1);
  });

  testWidgets(
    'erro ao cancelar mostra o texto do código e mantém a aula ativa',
    (tester) async {
      _telaDeCelular(tester);
      repo.erroCancelar = const ApiException(
        statusCode: 422,
        codigo: 'AULA_DATA_PASSADA',
      );
      repo.aulaDetalhe = detalheDeTeste(alunos: [alunoDeTeste(10, 'Ana Lima')]);
      await tester.pumpWidget(_app(const DetalheAulaScreen(idAula: 5)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancelar esta aula'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Cancelar aula'));
      await tester.pumpAndSettle();

      expect(find.text('Esta aula já passou.'), findsOneWidget);
      expect(find.text('Cancelar esta aula'), findsOneWidget);
      expect(find.text('Cancelada'), findsNothing);
    },
  );

  testWidgets('aula de outro professor mostra o erro e não lista alunos', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.erroDetalhe = const ApiException(
      statusCode: 403,
      codigo: 'ACESSO_NEGADO',
    );
    await tester.pumpWidget(_app(const DetalheAulaScreen(idAula: 5)));
    await tester.pumpAndSettle();

    expect(find.text(TextosEstado.erro), findsOneWidget);
    expect(find.textContaining('Alunos agendados'), findsNothing);
    expect(find.byType(CartaoAula), findsNothing);
  });
}
