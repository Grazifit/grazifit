import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/dialogo_confirmacao.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/agendamentos/data/agenda_repository.dart';
import 'package:grazifit_app/features/agendamentos/data/agendamento.dart';
import 'package:grazifit_app/features/agendamentos/data/aula.dart';
import 'package:grazifit_app/features/agendamentos/screens/tela_meus_agendamentos_aluno.dart';

// Agora fixo: a aula das 11:30 cai dentro da janela de 2 h; as demais, fora.
final _agora = DateTime(2026, 11, 29, 10, 0);

Agendamento _agendamento({
  required int id,
  String status = 'agendado',
  String data = '2026-12-02',
  String inicio = '07:00',
  String fim = '08:00',
  String categoria = 'pilates',
  String tipo = 'coletiva',
  String professor = 'Carla Dias',
  int vagas = 8,
}) => Agendamento(
  id: id,
  idAula: id + 100,
  status: status,
  dataAula: data,
  horarioInicio: inicio,
  horarioFim: fim,
  categoria: categoria,
  tipo: tipo,
  professor: professor,
  vagasMaxima: vagas,
);

class RepositorioFalso implements AgendaRepository {
  RepositorioFalso({this.proximos = const [], this.historico = const []});

  final List<Agendamento> proximos;
  final List<Agendamento> historico;
  final List<PeriodoAgendamento> periodosConsultados = [];
  final List<int> canceladas = [];
  ApiException? erroCancelar;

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
  }) async {
    periodosConsultados.add(periodo);
    return periodo == PeriodoAgendamento.futuro ? proximos : historico;
  }

  @override
  Future<void> cancelarAgendamento(int idAgendamento) async {
    final erro = erroCancelar;
    if (erro != null) throw erro;
    canceladas.add(idAgendamento);
  }
}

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

void _telaGrande(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _abrir(WidgetTester tester, RepositorioFalso repo) async {
  await tester.pumpWidget(
    _app(TelaMeusAgendamentosAluno(repository: repo, agora: () => _agora)),
  );
  await tester.pumpAndSettle();
}

Finder _botaoCancelar() => find.ancestor(
  of: find.text('Cancelar agendamento'),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);

void main() {
  testWidgets(
    'Meus agendamentos mostra Próximos e Histórico com os dados da aula',
    (tester) async {
      _telaGrande(tester);
      final repo = RepositorioFalso(
        proximos: [_agendamento(id: 1)],
        historico: [
          _agendamento(
            id: 2,
            status: 'presente',
            data: '2026-11-20',
            inicio: '18:00',
            fim: '19:00',
            categoria: 'crossfit',
            tipo: 'individual',
            professor: 'Diego Reis',
            vagas: 4,
          ),
        ],
      );

      await _abrir(tester, repo);

      expect(repo.periodosConsultados, [
        PeriodoAgendamento.futuro,
        PeriodoAgendamento.passado,
      ]);
      expect(find.text('Próximos'), findsOneWidget);
      expect(find.text('Histórico'), findsOneWidget);
      expect(find.text('07:00 - 08:00'), findsOneWidget);
      expect(find.text('Pilates'), findsOneWidget);
      expect(find.text('Em grupo'), findsOneWidget);
      expect(find.text('Carla Dias'), findsOneWidget);
      expect(find.text('8 vagas'), findsOneWidget);
      expect(find.text('18:00 - 19:00'), findsOneWidget);
      expect(find.text('Crossfit'), findsOneWidget);
      expect(find.text('Personal'), findsOneWidget);
      expect(find.text('Diego Reis'), findsOneWidget);
      expect(find.text('4 vagas'), findsOneWidget);
    },
  );

  testWidgets('Cancelar com mais de 2 h pede confirmação e atualiza a lista', (
    tester,
  ) async {
    _telaGrande(tester);
    final repo = RepositorioFalso(proximos: [_agendamento(id: 10)]);

    await _abrir(tester, repo);
    await tester.tap(_botaoCancelar());
    await tester.pumpAndSettle();

    expect(find.byKey(chaveDialogoConfirmacao), findsOneWidget);
    expect(find.text('Cancelar agendamento?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Cancelar aula'));
    await tester.pumpAndSettle();

    expect(repo.canceladas, [10]);
    expect(repo.periodosConsultados, hasLength(4));
    expect(find.text('Agendamento cancelado.'), findsOneWidget);
  });

  testWidgets('a menos de 2 h o cancelamento fica desabilitado com a frase', (
    tester,
  ) async {
    _telaGrande(tester);
    final repo = RepositorioFalso(
      proximos: [
        _agendamento(id: 20, data: '2026-11-29', inicio: '11:30', fim: '12:30'),
      ],
    );

    await _abrir(tester, repo);

    expect(
      find.text('Cancelamento só até 2 horas antes da aula.'),
      findsOneWidget,
    );
    expect(
      tester.widget<ButtonStyleButton>(_botaoCancelar()).onPressed,
      isNull,
    );
  });

  testWidgets('recusa do servidor ao cancelar mostra o texto do código', (
    tester,
  ) async {
    _telaGrande(tester);
    final repo = RepositorioFalso(proximos: [_agendamento(id: 30)])
      ..erroCancelar = const ApiException(
        statusCode: 409,
        codigo: 'AGENDAMENTO_FORA_DA_JANELA',
      );

    await _abrir(tester, repo);
    await tester.tap(_botaoCancelar());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cancelar aula'));
    await tester.pumpAndSettle();

    expect(repo.canceladas, isEmpty);
    expect(
      find.text('Fora do prazo permitido para agendar ou cancelar.'),
      findsOneWidget,
    );
  });

  testWidgets('sem agendamentos mostra o estado vazio', (tester) async {
    _telaGrande(tester);
    final repo = RepositorioFalso();

    await _abrir(tester, repo);

    expect(find.text('Você não tem agendamentos.'), findsOneWidget);
  });
}
