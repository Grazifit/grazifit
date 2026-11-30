import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/features/agendamentos/data/agenda_repository.dart';
import 'package:grazifit_app/features/agendamentos/data/agendamento.dart';
import 'package:grazifit_app/features/agendamentos/data/aula.dart';
import 'package:grazifit_app/features/agendamentos/screens/tela_agenda_aluno.dart';
import 'package:grazifit_app/features/agendamentos/screens/tela_detalhe_aula.dart';
import 'package:shared/dtos/aula_serializer.dart' show dataParaJson;

final _agora = DateTime(2026, 11, 29, 10, 0);

Aula _aula({String? professor}) => Aula(
  id: 1,
  data: '2026-11-29',
  horarioInicio: '07:00',
  horarioFim: '08:00',
  categoria: 'musculacao',
  tipo: 'coletiva',
  vagasOcupadas: 2,
  vagasTotais: 8,
  professor: professor,
);

class _RepositorioFalso implements AgendaRepository {
  _RepositorioFalso(this.aulasPorDia);

  final Map<String, List<Aula>> aulasPorDia;

  @override
  Future<List<Aula>> buscarAulas({
    required DateTime data,
    String? categoria,
  }) async => aulasPorDia[dataParaJson(data)] ?? const [];

  @override
  Future<void> agendarAula(int idAula) async {}

  @override
  Future<List<Agendamento>> buscarMeusAgendamentos({
    required PeriodoAgendamento periodo,
  }) async => const [];

  @override
  Future<void> cancelarAgendamento(int idAgendamento) async {}
}

Widget _app(Widget home) => MaterialApp(
  locale: const Locale('pt', 'BR'),
  supportedLocales: const [Locale('pt', 'BR'), Locale('en', 'US')],
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: home,
);

void main() {
  test('Aula.fromJson lê o nome do professor', () {
    final aula = Aula.fromJson({
      'id_aula': 1,
      'data': '2026-11-29',
      'hora_inicio': '07:00',
      'hora_fim': '08:00',
      'categoria': 'musculacao',
      'tipo': 'coletiva',
      'vagas_ocupadas': 2,
      'vagas_maxima': 8,
      'status': true,
      'professor': 'Ana Souza',
    });

    expect(aula.professor, 'Ana Souza');
  });

  test('Aula.fromJson deixa o professor nulo quando o campo não vem', () {
    final aula = Aula.fromJson({
      'id_aula': 1,
      'data': '2026-11-29',
      'hora_inicio': '07:00',
      'hora_fim': '08:00',
      'categoria': 'musculacao',
      'tipo': 'coletiva',
      'vagas_ocupadas': 2,
      'vagas_maxima': 8,
      'status': true,
    });

    expect(aula.professor, isNull);
  });

  testWidgets('card da agenda do dia mostra o nome do professor', (
    tester,
  ) async {
    final repo = _RepositorioFalso({
      '2026-11-29': [_aula(professor: 'Ana Souza')],
    });

    await tester.pumpWidget(
      _app(TelaAgendaAluno(repository: repo, agora: () => _agora)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ana Souza'), findsOneWidget);
  });

  testWidgets(
    'card da agenda não mostra linha de professor quando o nome vem vazio',
    (tester) async {
      final repo = _RepositorioFalso({
        '2026-11-29': [_aula(professor: '')],
      });

      await tester.pumpWidget(
        _app(TelaAgendaAluno(repository: repo, agora: () => _agora)),
      );
      await tester.pumpAndSettle();

      expect(find.text(''), findsNothing);
      expect(find.text('2 de 8 vagas'), findsOneWidget);
    },
  );

  testWidgets('detalhe da aula mostra o nome do professor', (tester) async {
    final repo = _RepositorioFalso(const {});

    await tester.pumpWidget(
      _app(
        TelaDetalheAula(
          aula: _aula(professor: 'Ana Souza'),
          repository: repo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ana Souza'), findsOneWidget);
  });

  testWidgets('detalhe da aula sem professor não mostra linha vazia', (
    tester,
  ) async {
    final repo = _RepositorioFalso(const {});

    await tester.pumpWidget(
      _app(TelaDetalheAula(aula: _aula(), repository: repo)),
    );
    await tester.pumpAndSettle();

    expect(find.text(''), findsNothing);
    expect(find.text('2 de 8 vagas'), findsOneWidget);
  });
}
