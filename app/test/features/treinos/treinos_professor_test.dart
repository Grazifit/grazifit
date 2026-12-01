import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/routing/professor_shell_screen.dart';
import 'package:grazifit_app/features/pessoas/screens/perfil_professor_screen.dart';
import 'package:grazifit_app/features/treinos/screens/pagina_treinos_professor.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, Object> _vinculo(int idAluno, String alunoNome) => {
  'id_vinculo': idAluno,
  'id_professor': 9,
  'professor_nome': 'Camila',
  'id_aluno': idAluno,
  'aluno_nome': alunoNome,
  'data_inicio': '2026-11-01',
  'status': true,
};

void main() {
  testWidgets('professor vincula aluno e aplica o treino em montagem', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Map<String, dynamic>? vinculoCriado;
    Map<String, dynamic>? treinoCriado;
    final api = ApiClient(
      baseUrl: 'http://api.teste',
      client: MockClient((req) async {
        final caminho = req.url.path;
        if (req.method == 'POST' && caminho == '/treinos') {
          treinoCriado = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response('{}', 201);
        }
        if (req.method == 'POST' && caminho == '/vinculos') {
          vinculoCriado = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(jsonEncode(_vinculo(17, 'Ana Lima')), 201);
        }
        final itens = switch (caminho) {
          '/vinculos/disponiveis' => [
            {'id_aluno': 17, 'nome': 'Ana Lima'},
          ],
          '/vinculos' when req.url.queryParameters['status'] == 'ativo' => [
            if (vinculoCriado != null) _vinculo(17, 'Ana Lima'),
          ],
          '/exercicio' => [
            {
              'id_exercicio': 22,
              'nome': 'Esteira',
              'tipo': 'cardio',
              'dificuldade': 'iniciante',
            },
          ],
          '/treinos' when treinoCriado != null => [
            {
              'id_treino': 51,
              ...treinoCriado!,
              'aluno_nome': 'Ana Lima',
              'professor_nome': 'Camila',
            },
          ],
          _ => <Map<String, dynamic>>[],
        };
        return http.Response(
          jsonEncode({'itens': itens, 'total': itens.length}),
          200,
        );
      }),
    );
    Repositorios.inicializar(api, idUsuario: () => 9, aoSair: () {});

    Future<void> avancar() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: const MaterialApp(home: ProfessorShellScreen()),
      ),
    );
    await avancar();
    expect(
      tester.getCenter(find.text('Treinos')).dx,
      lessThan(tester.getCenter(find.text('Perfil')).dx),
    );
    await tester.tap(find.text('Perfil'));
    await avancar();
    expect(find.byType(PerfilProfessorScreen), findsOneWidget);
    await tester.tap(find.text('Treinos').last);
    await avancar();
    await tester.tap(find.text('Personalizados'));
    await avancar();
    await tester.tap(find.text('Novo treino'));
    await avancar();
    expect(find.text('Selecionar professor'), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, 'Treino da Ana');
    await tester.tap(find.text('Selecionar aluno'));
    await avancar();
    expect(find.text('Ana Lima'), findsNothing);
    await tester.tap(find.text('Vincular aluno'));
    await avancar();
    await tester.tap(find.text('Ana Lima'));
    await avancar();
    await tester.tap(find.text('Vincular'));
    await avancar();
    await tester.tap(find.text('Vincular').last);
    await avancar();
    expect(vinculoCriado, {'id_aluno': 17});
    await tester.tap(find.text('Ana Lima'));
    await avancar();
    await tester.tap(find.text('Adicionar exercício'));
    await avancar();
    await tester.tap(find.text('Esteira'));
    await avancar();
    await tester.enterText(find.byType(TextFormField).first, '20');
    await tester.tap(find.text('Adicionar ao treino'));
    await avancar();
    await tester.tap(find.text('Aplicar treino'));
    await avancar();

    expect(treinoCriado, {
      'nome': 'Treino da Ana',
      'tipo': 'resistencia',
      'id_aluno': 17,
      'exercicios': [
        {'id_exercicio': 22, 'duracao_minutos': 20},
      ],
    });
    expect(find.text('Treino da Ana'), findsOneWidget);
    expect(find.text('Treino aplicado ao aluno.'), findsOneWidget);
  });

  testWidgets('aplicar um treino livre cria uma cópia vinculada ao aluno', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const modelo = {
      'id_treino': 3,
      'nome': 'Mobilidade da manhã',
      'tipo': 'mobilidade',
    };
    final gravacoes = <http.Request>[];
    final api = ApiClient(
      baseUrl: 'http://api.teste',
      client: MockClient((req) async {
        if (req.method != 'GET') gravacoes.add(req);
        final Map<String, dynamic> resposta = switch (req.url.path) {
          '/treinos/livres' => {
            'itens': [modelo],
            'total': 1,
          },
          '/treinos/livres/3' => {
            ...modelo,
            'exercicios': [
              {
                'id_exercicio': 5,
                'nome': 'Alongamento',
                'tipo': 'mobilidade',
                'ordem': 1,
                'dificuldade': 'iniciante',
                'series': 2,
                'duracao_segundos': 35,
              },
            ],
          },
          '/vinculos' when req.url.queryParameters['status'] == 'ativo' => {
            'itens': [_vinculo(19, 'Luís Silva')],
          },
          '/treinos' => {
            'itens': [
              if (gravacoes.isNotEmpty)
                {
                  ...modelo,
                  'id_treino': 8,
                  'aluno_nome': 'Luís Silva',
                  'professor_nome': 'Camila',
                },
            ],
          },
          _ => {},
        };
        return http.Response(
          jsonEncode(resposta),
          req.method == 'POST' ? 201 : 200,
        );
      }),
    );
    Repositorios.inicializar(api, idUsuario: () => 9, aoSair: () {});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: const MaterialApp(home: PaginaTreinosProfessor()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mobilidade da manhã'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Usar como base'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selecionar aluno'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Luís Silva'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aplicar treino'));
    await tester.pumpAndSettle();

    expect(gravacoes.single.method, 'POST');
    expect(gravacoes.single.url.path, '/treinos');
    expect(jsonDecode(gravacoes.single.body), {
      'nome': 'Mobilidade da manhã',
      'tipo': 'mobilidade',
      'id_aluno': 19,
      'exercicios': [
        {'id_exercicio': 5, 'series': 2, 'duracao_segundos': 35},
      ],
    });
    expect(find.text('Luís Silva · Camila'), findsOneWidget);
  });
}
