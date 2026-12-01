import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/features/exercicios/state/biblioteca_exercicios_admin_state.dart';
import 'package:grazifit_app/features/inicio/data/admin_repository.dart';
import 'package:grazifit_app/features/treinos/screens/pagina_montar_treino_livre_admin.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _AdminFalso implements AdminRepository {
  final criados =
      <({String nome, String tipo, List<ExercicioDoTreinoLivre> exercicios})>[];

  @override
  Future<List<ExercicioBibliotecaAdminItem>> buscarExercicios() async => const [
    ExercicioBibliotecaAdminItem(
      id: 5,
      nome: 'Supino reto',
      dificuldade: 'intermediario',
    ),
    ExercicioBibliotecaAdminItem(
      id: 9,
      nome: 'Agachamento',
      dificuldade: 'iniciante',
    ),
  ];

  @override
  Future<void> criarTreinoLivre({
    required String nome,
    required String tipo,
    required List<ExercicioDoTreinoLivre> exercicios,
  }) async {
    criados.add((nome: nome, tipo: tipo, exercicios: exercicios));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('AdminRepositoryHttp.criarTreinoLivre', () {
    test('POST /treinos com os exercicios na ordem da lista', () async {
      final enviadas = <http.Request>[];
      final api = ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async {
          enviadas.add(request);
          return http.Response('{"id_treino": 1}', 201);
        }),
      );

      await AdminRepositoryHttp(api).criarTreinoLivre(
        nome: 'Full body',
        tipo: 'resistencia',
        exercicios: const [
          (idExercicio: 5, series: 3, repeticoes: 12, carga: '20 kg', duracaoMinutos: null, duracaoSegundos: null),
          (idExercicio: 2, series: 4, repeticoes: 8, carga: 'peso do corpo', duracaoMinutos: null, duracaoSegundos: null),
        ],
      );

      expect(enviadas.single.method, 'POST');
      expect(enviadas.single.url.path, '/treinos');
      expect(jsonDecode(enviadas.single.body), {
        'nome': 'Full body',
        'tipo': 'resistencia',
        'exercicios': [
          {'id_exercicio': 5, 'series': 3, 'repeticoes': 12, 'carga': '20 kg'},
          {
            'id_exercicio': 2,
            'series': 4,
            'repeticoes': 8,
            'carga': 'peso do corpo',
          },
        ],
      });
    });
  });

  group('PaginaMontarTreinoLivreAdmin', () {
    late _AdminFalso admin;

    setUp(() {
      admin = _AdminFalso();
      Repositorios.admin = admin;
    });

    Future<void> abrir(WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const PaginaMontarTreinoLivreAdmin(),
                    ),
                  ),
                  child: const Text('abrir'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
    }

    /// O botao "Adicionar exercicio" mostra um spinner enquanto a biblioteca
    /// esta aberta; `pumpAndSettle` nunca assenta com ele animando.
    Future<void> avancar(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    Finder campoDoFormulario(int indice) =>
        find.byType(TextFormField).at(indice);

    testWidgets('escolhe da biblioteca, informa series/reps/carga e salva', (
      tester,
    ) async {
      await abrir(tester);

      await tester.enterText(find.byType(TextFormField).first, 'Full body');
      await tester.tap(find.text('Adicionar exercício'));
      await avancar(tester);

      // Biblioteca em modo de selecao: sem o botao de novo exercicio.
      expect(find.text('Supino reto'), findsOneWidget);
      expect(find.text('Agachamento'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text('Personalizados'), findsNothing);
      expect(find.text('Treinos livres'), findsNothing);
      await tester.tap(find.text('Supino reto'));
      await avancar(tester);

      // Tela de dados: a API exige series, repeticoes e carga.
      expect(find.text('Adicionar exercício'), findsOneWidget);
      expect(find.text('Adicionar ao treino'), findsOneWidget);
      await tester.tap(find.text('Adicionar ao treino'));
      await avancar(tester);
      expect(
        find.text('Adicionar ao treino'),
        findsOneWidget,
        reason: 'campos vazios: continua na tela',
      );
      expect(find.text('Informe um número maior que 0'), findsNWidgets(2));
      expect(find.text('Informe a carga'), findsOneWidget);

      await tester.enterText(campoDoFormulario(0), '3');
      await tester.enterText(campoDoFormulario(1), '10');
      await tester.enterText(campoDoFormulario(2), '20 kg');
      await tester.tap(find.text('Adicionar ao treino'));
      await avancar(tester);

      expect(find.text('Adicionar ao treino'), findsNothing);
      expect(find.text('Supino reto'), findsOneWidget);
      expect(find.text('3 × 10 · 20 kg'), findsOneWidget);

      await tester.tap(find.text('Salvar treino livre'));
      await avancar(tester);

      expect(admin.criados, hasLength(1));
      final criado = admin.criados.single;
      expect(criado.nome, 'Full body');
      expect(criado.tipo, 'resistencia');
      expect(criado.exercicios, [
        (idExercicio: 5, series: 3, repeticoes: 10, carga: '20 kg', duracaoMinutos: null, duracaoSegundos: null),
      ]);
      // Volta para a tela anterior e avisa.
      expect(find.text('abrir'), findsOneWidget);
      expect(find.text('Treino livre salvo.'), findsOneWidget);
    });

    testWidgets('voltar pela seta nao adiciona o exercicio', (tester) async {
      await abrir(tester);

      await tester.tap(find.text('Adicionar exercício'));
      await avancar(tester);
      await tester.tap(find.text('Agachamento'));
      await avancar(tester);
      await tester.tap(find.byIcon(Icons.chevron_left));
      await avancar(tester);

      expect(find.text('Adicionar ao treino'), findsNothing);
      expect(find.text('Nenhum exercício adicionado.'), findsOneWidget);
    });
  });
}
