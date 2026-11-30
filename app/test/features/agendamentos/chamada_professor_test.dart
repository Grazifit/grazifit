import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/agendamentos/screens/chamada_screen.dart';

import '../aulas/repositorio_aulas_professor_falso.dart';

Widget _app(Widget home) => ProviderScope(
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

  testWidgets('contador usa o total de agendados informado pelo servidor', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.aulaDetalhe = detalheDeTeste(
      alunos: [
        for (var i = 1; i <= 100; i++) alunoDeTeste(i, 'Aluno $i'),
      ],
      totalAlunos: 150,
    );
    await tester.pumpWidget(_app(const ChamadaScreen(idAula: 5)));
    await tester.pumpAndSettle();

    expect(find.text('0 de 150 marcados'), findsOneWidget);
    expect(find.text('Encerrar chamada'), findsOneWidget);
    await tester.tap(find.text('Encerrar chamada'));
    await tester.pumpAndSettle();
    expect(repo.presencasEnviadas, isNull);
  });

  testWidgets(
    'marca presente ou faltou por aluno e encerra com a lista completa',
    (tester) async {
      _telaDeCelular(tester);
      repo.aulaDetalhe = detalheDeTeste(
        alunos: [alunoDeTeste(10, 'Ana Lima'), alunoDeTeste(11, 'Bruno Melo')],
      );
      await tester.pumpWidget(_app(const ChamadaScreen(idAula: 5)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Presente').at(0));
      await tester.pump();
      await tester.tap(find.text('Faltou').at(1));
      await tester.pump();
      expect(find.text('2 de 2 marcados'), findsOneWidget);

      await tester.tap(find.text('Encerrar chamada'));
      await tester.pumpAndSettle();

      expect(repo.presencasEnviadas, {10: true, 11: false});
      expect(
        find.text('Chamada encerrada · 1 presente, 1 falta'),
        findsOneWidget,
      );
      expect(find.text('Chamada encerrada'), findsOneWidget);
    },
  );

  testWidgets('encerrar fica desabilitado enquanto há aluno sem marcação', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.aulaDetalhe = detalheDeTeste(
      alunos: [alunoDeTeste(10, 'Ana Lima'), alunoDeTeste(11, 'Bruno Melo')],
    );
    await tester.pumpWidget(_app(const ChamadaScreen(idAula: 5)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Presente').at(0));
    await tester.pump();
    await tester.tap(find.text('Encerrar chamada'));
    await tester.pumpAndSettle();

    expect(find.text('1 de 2 marcados'), findsOneWidget);
    expect(repo.chamadas, ['detalhe']);
  });

  testWidgets('chamada já encerrada abre com as marcações salvas', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.aulaDetalhe = detalheDeTeste(
      alunos: [
        alunoDeTeste(10, 'Ana Lima', status: 'presente'),
        alunoDeTeste(11, 'Bruno Melo', status: 'faltou'),
      ],
    );
    await tester.pumpWidget(_app(const ChamadaScreen(idAula: 5)));
    await tester.pumpAndSettle();

    expect(
      find.text('Chamada encerrada · 1 presente, 1 falta'),
      findsOneWidget,
    );
    expect(repo.chamadas, ['detalhe']);
  });

  testWidgets(
    'depois de encerrada, corrige a presença e mostra a nova situação',
    (tester) async {
      _telaDeCelular(tester);
      repo.aulaDetalhe = detalheDeTeste(
        alunos: [
          alunoDeTeste(10, 'Ana Lima', status: 'presente'),
          alunoDeTeste(11, 'Bruno Melo', status: 'faltou'),
        ],
      );
      await tester.pumpWidget(_app(const ChamadaScreen(idAula: 5)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Faltou').at(0));
      await tester.pumpAndSettle();

      expect(repo.correcoes, [(10, false)]);
      expect(repo.chamadas.contains('encerrar'), isFalse);
      expect(
        find.text('Chamada encerrada · 0 presentes, 2 faltas'),
        findsOneWidget,
      );
    },
  );

  testWidgets('estado encerrado mostra o aviso e o botão desabilitado', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.aulaDetalhe = detalheDeTeste(
      alunos: [
        alunoDeTeste(10, 'Ana Lima', status: 'presente'),
        alunoDeTeste(11, 'Bruno Melo', status: 'faltou'),
      ],
    );
    await tester.pumpWidget(_app(const ChamadaScreen(idAula: 5)));
    await tester.pumpAndSettle();

    expect(
      find.text('Chamada encerrada · 1 presente, 1 falta'),
      findsOneWidget,
    );
    final botao = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Chamada encerrada'),
    );
    expect(botao.onPressed, isNull);
  });

  testWidgets('cada aluno tem dois botões: Presente e Faltou', (tester) async {
    _telaDeCelular(tester);
    repo.aulaDetalhe = detalheDeTeste(
      alunos: [alunoDeTeste(10, 'Ana Lima'), alunoDeTeste(11, 'Bruno Melo')],
    );
    await tester.pumpWidget(_app(const ChamadaScreen(idAula: 5)));
    await tester.pumpAndSettle();

    expect(find.text('Presente'), findsNWidgets(2));
    expect(find.text('Faltou'), findsNWidgets(2));
  });

  testWidgets('tocar de novo na opção marcada desfaz a marcação', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.aulaDetalhe = detalheDeTeste(alunos: [alunoDeTeste(10, 'Ana Lima')]);
    await tester.pumpWidget(_app(const ChamadaScreen(idAula: 5)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Presente'));
    await tester.pump();
    expect(find.text('1 de 1 marcados'), findsOneWidget);
    await tester.tap(find.text('Presente'));
    await tester.pump();
    expect(find.text('0 de 1 marcados'), findsOneWidget);
  });

  testWidgets('erro ao encerrar mostra o texto do código e não muda o estado', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.erroChamada = const ApiException(
      statusCode: 422,
      codigo: 'AULA_INATIVA',
    );
    repo.aulaDetalhe = detalheDeTeste(alunos: [alunoDeTeste(10, 'Ana Lima')]);
    await tester.pumpWidget(_app(const ChamadaScreen(idAula: 5)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Presente'));
    await tester.pump();
    await tester.tap(find.text('Encerrar chamada'));
    await tester.pumpAndSettle();

    expect(find.text('Esta aula foi cancelada.'), findsOneWidget);
    expect(find.text('Encerrar chamada'), findsOneWidget);
    expect(find.textContaining('Chamada encerrada'), findsNothing);
  });

  testWidgets('erro ao corrigir presença mantém a marcação anterior', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.erroCorrecao = const ApiException(
      statusCode: 409,
      codigo: 'REGISTRO_EM_USO',
    );
    repo.aulaDetalhe = detalheDeTeste(
      alunos: [
        alunoDeTeste(10, 'Ana Lima', status: 'presente'),
        alunoDeTeste(11, 'Bruno Melo', status: 'faltou'),
      ],
    );
    await tester.pumpWidget(_app(const ChamadaScreen(idAula: 5)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Faltou').at(0));
    await tester.pumpAndSettle();

    expect(
      find.text('Este registro está em uso e não pode ser removido.'),
      findsOneWidget,
    );
    expect(
      find.text('Chamada encerrada · 1 presente, 1 falta'),
      findsOneWidget,
    );
    expect(repo.correcoes, isEmpty);
  });
}
