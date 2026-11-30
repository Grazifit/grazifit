import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/design_system/components/texto_data_cabecalho.dart';
import 'package:grazifit_app/features/aulas/data/aulas_professor_repository.dart';
import 'package:grazifit_app/features/aulas/screens/minha_agenda_screen.dart';
import 'package:grazifit_app/features/aulas/widgets/cartao_aula.dart';

import 'repositorio_aulas_professor_falso.dart';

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

  testWidgets('mostra as aulas do dia com horário, categoria, tipo e vagas', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.agenda = AgendaProfessor(
      data: '2026-11-29',
      aulas: [
        aulaDeTeste(),
        aulaDeTeste(
          idAula: 6,
          horario: '09:00 - 10:00',
          modalidade: 'Spinning',
          tipo: 'Personal',
          vagasOcupadas: 1,
          vagasTotais: 1,
        ),
      ],
    );
    await tester.pumpWidget(_app(const MinhaAgendaScreen()));
    await tester.pumpAndSettle();

    expect(find.text('07:00 - 08:00'), findsOneWidget);
    expect(find.text('Pilates'), findsOneWidget);
    expect(find.text('Em grupo'), findsOneWidget);
    expect(find.text('3 de 8 vagas'), findsOneWidget);
    expect(find.text('09:00 - 10:00'), findsOneWidget);
    expect(find.text('Spinning'), findsOneWidget);
    expect(find.text('Personal'), findsOneWidget);
    expect(repo.chamadas, ['agenda']);
  });

  testWidgets(
    'data do cabeçalho segue o formato por extenso da agenda do aluno',
    (tester) async {
      _telaDeCelular(tester);
      repo.agenda = AgendaProfessor(data: '2026-11-29', aulas: [aulaDeTeste()]);
      await tester.pumpWidget(_app(const MinhaAgendaScreen()));
      await tester.pumpAndSettle();

      final texto = find.text('Domingo, 29 de novembro');
      expect(texto, findsOneWidget);
      expect(
        find.ancestor(of: texto, matching: find.byType(TextoDataCabecalho)),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.chevron_left), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    },
  );

  testWidgets('dia sem aulas mostra o estado vazio', (tester) async {
    _telaDeCelular(tester);
    await tester.pumpWidget(_app(const MinhaAgendaScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Nenhuma aula hoje.'), findsOneWidget);
    expect(find.byType(CartaoAula), findsNothing);
  });

  testWidgets('tocar em uma aula abre o detalhe com os alunos agendados', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.agenda = AgendaProfessor(data: '2026-11-29', aulas: [aulaDeTeste()]);
    repo.aulaDetalhe = detalheDeTeste(
      aula: aulaDeTeste(),
      alunos: [alunoDeTeste(10, 'Ana Lima'), alunoDeTeste(11, 'Bruno Melo')],
    );
    await tester.pumpWidget(_app(const MinhaAgendaScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('07:00 - 08:00'));
    await tester.pumpAndSettle();

    expect(find.text('Detalhe da aula'), findsOneWidget);
    expect(find.text('Alunos agendados (2)'), findsOneWidget);
    expect(find.text('Ana Lima'), findsOneWidget);
    expect(repo.chamadas, ['agenda', 'detalhe']);
  });

  testWidgets('seta avança para o dia seguinte e busca as aulas desse dia', (
    tester,
  ) async {
    _telaDeCelular(tester);
    repo.agenda = AgendaProfessor(data: '2026-11-29', aulas: [aulaDeTeste()]);
    repo.porDia = {
      '2026-11-30': AgendaProfessor(
        data: '2026-11-30',
        aulas: [aulaDeTeste(idAula: 7, horario: '09:00 - 10:00')],
      ),
    };
    await tester.pumpWidget(
      _app(MinhaAgendaScreen(agora: () => DateTime(2026, 11, 29))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();

    expect(repo.datasConsultadas.last, '2026-11-30');
    expect(find.text('Segunda, 30 de novembro'), findsOneWidget);
    expect(find.text('09:00 - 10:00'), findsOneWidget);
    expect(find.text('07:00 - 08:00'), findsNothing);
  });

  testWidgets('seta volta ao dia anterior e não passa de hoje', (tester) async {
    _telaDeCelular(tester);
    repo.agenda = AgendaProfessor(data: '2026-11-29', aulas: [aulaDeTeste()]);
    await tester.pumpWidget(
      _app(MinhaAgendaScreen(agora: () => DateTime(2026, 11, 29))),
    );
    await tester.pumpAndSettle();

    final anterior = find.widgetWithIcon(IconButton, Icons.chevron_left);
    expect(tester.widget<IconButton>(anterior).onPressed, isNull);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(anterior).onPressed, isNotNull);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();

    expect(repo.datasConsultadas.last, '2026-11-29');
    expect(find.text('Domingo, 29 de novembro'), findsOneWidget);
    expect(tester.widget<IconButton>(anterior).onPressed, isNull);
  });

  testWidgets('seletor de data troca o dia escolhido', (tester) async {
    _telaDeCelular(tester);
    repo.agenda = AgendaProfessor(data: '2026-11-29', aulas: [aulaDeTeste()]);
    repo.porDia = {
      '2026-11-30': AgendaProfessor(
        data: '2026-11-30',
        aulas: [aulaDeTeste(idAula: 7, horario: '09:00 - 10:00')],
      ),
    };
    await tester.pumpWidget(
      _app(MinhaAgendaScreen(agora: () => DateTime(2026, 11, 29))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Domingo, 29 de novembro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(repo.datasConsultadas.last, '2026-11-30');
    expect(find.text('Segunda, 30 de novembro'), findsOneWidget);
    expect(find.text('09:00 - 10:00'), findsOneWidget);
  });

  testWidgets('cada troca de dia faz uma requisição de agenda', (tester) async {
    _telaDeCelular(tester);
    repo.agenda = AgendaProfessor(data: '2026-11-29', aulas: [aulaDeTeste()]);
    await tester.pumpWidget(
      _app(MinhaAgendaScreen(agora: () => DateTime(2026, 11, 29))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();

    // Primeira carga (hoje) + três trocas.
    expect(repo.chamadas, ['agenda', 'agenda', 'agenda', 'agenda']);
    expect(repo.datasConsultadas, [null, '2026-11-30', '2026-12-01', '2026-11-30']);
  });
}

