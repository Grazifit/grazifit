import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/agendamentos/data/agenda_repository.dart';
import 'package:grazifit_app/features/agendamentos/data/agendamento.dart';
import 'package:grazifit_app/features/agendamentos/data/aula.dart';
import 'package:grazifit_app/features/agendamentos/screens/tela_agenda_aluno.dart';
import 'package:shared/dtos/aula_serializer.dart' show dataParaJson;

final _agora = DateTime(2026, 11, 29, 10, 0);

Aula _aula({
  required int id,
  String data = '2026-11-29',
  String inicio = '07:00',
  String fim = '08:00',
  String categoria = 'musculacao',
  int ocupadas = 2,
  int total = 8,
  bool ativa = true,
}) => Aula(
  id: id,
  data: data,
  horarioInicio: inicio,
  horarioFim: fim,
  categoria: categoria,
  tipo: 'coletiva',
  vagasOcupadas: ocupadas,
  vagasTotais: total,
  ativa: ativa,
);

class RepositorioFalso implements AgendaRepository {
  RepositorioFalso({this.porDia = const {}, this.aulasDo});

  final Map<String, List<Aula>> porDia;
  final Future<List<Aula>> Function(DateTime, String?)? aulasDo;

  final List<DateTime> datasConsultadas = [];
  final List<String?> categoriasConsultadas = [];
  final List<int> agendadas = [];
  ApiException? erroAgendar;

  @override
  Future<List<Aula>> buscarAulas({
    required DateTime data,
    String? categoria,
  }) async {
    datasConsultadas.add(data);
    categoriasConsultadas.add(categoria);
    final chamada = aulasDo;
    if (chamada != null) return chamada(data, categoria);
    return porDia[dataParaJson(data)] ?? const [];
  }

  @override
  Future<void> agendarAula(int idAula) async {
    final erro = erroAgendar;
    if (erro != null) throw erro;
    agendadas.add(idAula);
  }

  @override
  Future<List<Agendamento>> buscarMeusAgendamentos({
    required PeriodoAgendamento periodo,
  }) async => const [];

  @override
  Future<void> cancelarAgendamento(int idAgendamento) async {}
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

Finder _chipCategoria(String nome) => find.descendant(
  of: find.byWidgetPredicate(
    (w) => w is ListView && w.scrollDirection == Axis.horizontal,
  ),
  matching: find.text(nome),
);

void main() {
  testWidgets(
    'agenda mostra as aulas de hoje com estados Disponível, Lotada e Cancelada',
    (tester) async {
      _telaGrande(tester);
      final repo = RepositorioFalso(
        porDia: {
          '2026-11-29': [
            _aula(id: 1, inicio: '07:00', fim: '08:00', ocupadas: 2),
            _aula(id: 2, inicio: '08:00', fim: '09:00', ocupadas: 8),
            _aula(id: 3, inicio: '09:00', fim: '10:00', ativa: false),
          ],
        },
      );

      await tester.pumpWidget(
        _app(TelaAgendaAluno(repository: repo, agora: () => _agora)),
      );
      await tester.pumpAndSettle();

      expect(repo.datasConsultadas.single, DateTime(2026, 11, 29));
      expect(find.text('Domingo, 29 de novembro'), findsOneWidget);
      expect(find.text('Disponível'), findsOneWidget);
      expect(find.text('Lotada'), findsOneWidget);
      expect(find.text('Cancelada'), findsOneWidget);
    },
  );

  testWidgets('seletor de dia troca a lista com uma requisição por troca', (
    tester,
  ) async {
    _telaGrande(tester);
    final repo = RepositorioFalso(
      porDia: {
        '2026-11-29': [_aula(id: 1)],
        '2026-11-30': [_aula(id: 2, inicio: '09:00', fim: '10:00')],
      },
    );

    await tester.pumpWidget(
      _app(TelaAgendaAluno(repository: repo, agora: () => _agora)),
    );
    await tester.pumpAndSettle();
    expect(find.text('07:00 – 08:00'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();

    expect(repo.datasConsultadas, hasLength(2));
    expect(repo.datasConsultadas.last, DateTime(2026, 11, 30));
    expect(find.text('Segunda, 30 de novembro'), findsOneWidget);
    expect(find.text('09:00 – 10:00'), findsOneWidget);
    expect(find.text('07:00 – 08:00'), findsNothing);
  });

  testWidgets('chip de categoria filtra a lista do dia pela categoria', (
    tester,
  ) async {
    _telaGrande(tester);
    final repo = RepositorioFalso(
      aulasDo: (data, categoria) async => categoria == 'funcional'
          ? [
              _aula(
                id: 2,
                inicio: '09:00',
                fim: '10:00',
                categoria: 'funcional',
              ),
            ]
          : [
              _aula(id: 1),
              _aula(
                id: 2,
                inicio: '09:00',
                fim: '10:00',
                categoria: 'funcional',
              ),
            ],
    );

    await tester.pumpWidget(
      _app(TelaAgendaAluno(repository: repo, agora: () => _agora)),
    );
    await tester.pumpAndSettle();
    expect(find.text('07:00 – 08:00'), findsOneWidget);

    await tester.tap(_chipCategoria('Funcional'));
    await tester.pumpAndSettle();

    expect(repo.categoriasConsultadas.last, 'funcional');
    expect(repo.datasConsultadas, hasLength(2));
    expect(find.text('07:00 – 08:00'), findsNothing);
    expect(find.text('09:00 – 10:00'), findsOneWidget);
  });

  testWidgets('Agendar na aula disponível confirma e mostra Já agendada', (
    tester,
  ) async {
    _telaGrande(tester);
    final repo = RepositorioFalso(
      porDia: {
        '2026-11-29': [_aula(id: 7)],
      },
    );

    await tester.pumpWidget(
      _app(TelaAgendaAluno(repository: repo, agora: () => _agora)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('07:00 – 08:00'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ElevatedButton, 'Agendar'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Agendar'));
    await tester.pumpAndSettle();

    expect(repo.agendadas, [7]);
    expect(find.text('Já agendada'), findsOneWidget);
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Já agendada'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets(
    'aula lotada ou cancelada desabilita Agendar e explica o motivo',
    (tester) async {
      _telaGrande(tester);
      final repo = RepositorioFalso(
        porDia: {
          '2026-11-29': [
            _aula(id: 1, ocupadas: 8),
            _aula(id: 2, inicio: '09:00', fim: '10:00', ativa: false),
          ],
        },
      );

      await tester.pumpWidget(
        _app(TelaAgendaAluno(repository: repo, agora: () => _agora)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('07:00 – 08:00'));
      await tester.pumpAndSettle();
      expect(find.text('Não há vagas livres nesta aula.'), findsOneWidget);
      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'Aula lotada'),
            )
            .onPressed,
        isNull,
      );

      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('09:00 – 10:00'));
      await tester.pumpAndSettle();
      expect(find.text('Esta aula foi cancelada.'), findsOneWidget);
      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'Aula cancelada'),
            )
            .onPressed,
        isNull,
      );
      expect(repo.agendadas, isEmpty);
    },
  );

  testWidgets(
    'recusa do servidor no agendamento mostra o texto do código e mantém Agendar',
    (tester) async {
      _telaGrande(tester);
      final repo =
          RepositorioFalso(
              porDia: {
                '2026-11-29': [_aula(id: 1)],
              },
            )
            ..erroAgendar = const ApiException(
              statusCode: 409,
              codigo: 'AULA_SEM_VAGAS',
            );

      await tester.pumpWidget(
        _app(TelaAgendaAluno(repository: repo, agora: () => _agora)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('07:00 – 08:00'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Agendar'));
      await tester.pumpAndSettle();

      expect(find.text('Esta aula não tem mais vagas.'), findsOneWidget);
      expect(find.text('Já agendada'), findsNothing);
      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'Agendar'),
            )
            .onPressed,
        isNotNull,
      );
    },
  );
}
