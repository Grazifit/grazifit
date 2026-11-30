import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/texto_data_cabecalho.dart';
import 'package:grazifit_app/features/agendamentos/data/agenda_repository.dart';
import 'package:grazifit_app/features/agendamentos/data/agendamento.dart';
import 'package:grazifit_app/features/agendamentos/data/aula.dart';
import 'package:grazifit_app/features/agendamentos/screens/tela_agenda_aluno.dart';

final _agora = DateTime(2026, 11, 29, 10, 0);

class _RepositorioVazio implements AgendaRepository {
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

void _tamanho(WidgetTester tester, double largura, double altura) {
  tester.view.physicalSize = Size(largura, altura);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('cabeçalho da agenda do aluno mostra a data por extenso', (
    tester,
  ) async {
    _tamanho(tester, 430, 2400);
    await tester.pumpWidget(
      _app(
        TelaAgendaAluno(repository: _RepositorioVazio(), agora: () => _agora),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Domingo, 29 de novembro'), findsOneWidget);
  });

  for (final tamanho in const [Size(320, 640), Size(360, 800)]) {
    testWidgets(
      'agenda do aluno não tem overflow em ${tamanho.width.toInt()} px',
      (tester) async {
        _tamanho(tester, tamanho.width, tamanho.height);
        await tester.pumpWidget(
          _app(
            TelaAgendaAluno(
              repository: _RepositorioVazio(),
              agora: () => _agora,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'cabeçalho compartilhado de data não tem overflow em ${tamanho.width.toInt()} px',
      (tester) async {
        _tamanho(tester, tamanho.width, tamanho.height);
        await tester.pumpWidget(
          _app(
            const Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: TextoDataCabecalho(
                  'Quarta-feira, 30 de setembro de 2026 extenso',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  }
}
