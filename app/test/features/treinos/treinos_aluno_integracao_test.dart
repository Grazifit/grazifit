import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/features/treinos/data/treinos_repository_http.dart';
import 'package:grazifit_app/features/treinos/screens/tela_treino_aluno.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('aluno lista os treinos disponíveis e abre os exercícios', (
    tester,
  ) async {
    final requisicoes = <http.Request>[];
    final personalizado = {
      'id_treino': 17,
      'id_aluno': 5,
      'id_admin': null,
      'id_professor': 2,
      'professor_nome': 'Carla Dias',
      'nome': 'Treino A',
      'tipo': 'forca',
    };
    final livre = {
      'id_treino': 31,
      'id_aluno': null,
      'id_admin': 1,
      'id_professor': null,
      'professor_nome': null,
      'nome': 'Circuito aberto',
      'tipo': 'cardio',
      'exercicios': [
        {
          'id_exercicio': 5,
          'tipo': 'cardio',
          'nome': 'Bicicleta',
          'duracao_minutos': 30,
        },
      ],
    };
    final repositorio = TreinosRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        token: () => 'token-do-aluno',
        client: MockClient((pedido) async {
          requisicoes.add(pedido);
          final json = switch (pedido.url.path) {
            '/treinos' => {
              'itens': [
                pedido.url.queryParameters['offset'] == '0'
                    ? personalizado
                    : livre,
              ],
              'total': 2,
            },
            '/treinos/17' => {
              ...personalizado,
              'exercicios': [
                {
                  'id_exercicio': 2,
                  'tipo': 'musculacao',
                  'nome': 'Agachamento',
                  'series': 3,
                  'repeticoes': 12,
                  'carga': 'peso do corpo',
                },
                {
                  'id_exercicio': 7,
                  'tipo': 'mobilidade',
                  'nome': 'Rotação',
                  'series': 2,
                  'duracao_segundos': 40,
                },
              ],
            },
            '/treinos/31' => livre,
            _ => throw StateError('Rota inesperada: ${pedido.url.path}'),
          };
          return http.Response(jsonEncode(json), 200);
        }),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: TelaTreinosAluno(
            repository: repositorio,
            mostrarNavegacaoInferior: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Feitos para você · Carla Dias'), findsOneWidget);
    expect(find.text('Treinos livres'), findsOneWidget);
    expect(requisicoes.map((p) => p.url.queryParameters['offset']), ['0', '1']);

    await tester.tap(find.text('Treino A'));
    await tester.pumpAndSettle();
    expect(find.text('Agachamento · 3 × 12 · peso do corpo'), findsOneWidget);
    expect(find.text('Rotação · 2 × 40 s'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Circuito aberto'));
    await tester.pumpAndSettle();
    expect(find.text('Bicicleta · 30 min'), findsOneWidget);
    expect(find.textContaining('por null'), findsNothing);
    expect(requisicoes.map((p) => p.url.path), [
      '/treinos',
      '/treinos',
      '/treinos/17',
      '/treinos/31',
    ]);
    expect(
      requisicoes.every(
        (p) => p.headers['authorization'] == 'Bearer token-do-aluno',
      ),
      isTrue,
    );
  });
}
