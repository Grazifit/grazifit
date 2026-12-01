// Avaliação física (aluno e professor) com o fundo claro do
// cadastro de professor (0xFFF3F4F6), sem o FundoTela granulado, e campos que
// continuam se destacando do fundo.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/fundo_tela.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/features/avaliacoes/screens/avaliacao_fisica_professor_screen.dart';
import 'package:grazifit_app/features/avaliacoes/screens/avaliacao_fisica_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _fundoClaro = Color(0xFFF3F4F6);

ApiClient _apiSemDados() => ApiClient(
  baseUrl: 'https://example.test',
  client: MockClient((_) async => http.Response('{}', 404)),
);

Future<void> _confereFundo(WidgetTester tester, Type tela) async {
  final scaffold = tester.widget<Scaffold>(
    find
        .descendant(of: find.byType(tela), matching: find.byType(Scaffold))
        .first,
  );
  expect(scaffold.backgroundColor, _fundoClaro);
  expect(find.byType(FundoTela), findsNothing);

  // Campos: preenchimento diferente do fundo (continuam visíveis).
  final campos = tester.widgetList<TextField>(find.byType(TextField));
  expect(campos, isNotEmpty);
  for (final campo in campos) {
    final preenchimento = campo.decoration?.fillColor;
    expect(campo.decoration?.filled, isTrue);
    expect(preenchimento, isNot(_fundoClaro));
    expect(preenchimento, Colors.white);
  }
}

void main() {
  testWidgets('avaliação física do aluno usa o fundo claro, sem FundoTela', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(_apiSemDados())],
        child: const MaterialApp(home: AvaliacaoFisicaScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await _confereFundo(tester, AvaliacaoFisicaScreen);
  });

  testWidgets('avaliação física do professor usa o mesmo fundo claro', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(_apiSemDados())],
        child: const MaterialApp(
          home: AvaliacaoFisicaProfessorScreen(idAluno: 5, nomeAluno: 'Ana'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await _confereFundo(tester, AvaliacaoFisicaProfessorScreen);
  });
}
