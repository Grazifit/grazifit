import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/features/exercicios/screens/biblioteca_exercicios_admin_screen.dart';
import 'package:grazifit_app/features/exercicios/screens/novo_exercicio_admin_screen.dart';
import 'package:grazifit_app/features/exercicios/state/biblioteca_exercicios_admin_state.dart';
import 'package:grazifit_app/features/exercicios/state/novo_exercicio_admin_form_state.dart';
import 'package:grazifit_app/features/exercicios/state/tipo_exercicio.dart';
import 'package:grazifit_app/features/inicio/data/admin_repository.dart';
import 'package:grazifit_app/features/treinos/screens/pagina_montar_treino_livre_admin.dart';
import 'package:grazifit_app/features/treinos/state/treino_livre_detalhe_admin_state.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _AdminFalso implements AdminRepository {
  final criados = <List<ExercicioDoTreinoLivre>>[];

  @override
  Future<List<ExercicioBibliotecaAdminItem>> buscarExercicios() async => const [
        ExercicioBibliotecaAdminItem(
          id: 5,
          nome: 'Supino reto',
          dificuldade: 'intermediario',
        ),
        ExercicioBibliotecaAdminItem(
          id: 6,
          nome: 'Esteira',
          dificuldade: 'iniciante',
          tipo: 'cardio',
        ),
        ExercicioBibliotecaAdminItem(
          id: 7,
          nome: 'Alongamento de posterior',
          dificuldade: 'iniciante',
          tipo: 'mobilidade',
        ),
      ];

  @override
  Future<void> criarTreinoLivre({
    required String nome,
    required String tipo,
    required List<ExercicioDoTreinoLivre> exercicios,
  }) async {
    criados.add(exercicios);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AdminRepositoryHttp _repo(
  List<http.Request> enviadas, {
  String corpo = '{}',
  int status = 200,
}) => AdminRepositoryHttp(
  ApiClient(
    baseUrl: 'http://api.teste',
    client: MockClient((r) async {
      enviadas.add(r);
      return http.Response(corpo, status);
    }),
  ),
);

void telaGrande(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('resumo da prescrição', () {
    test('curto, na forma do tipo', () {
      expect(
        resumoDaPrescricao(
          tipo: 'musculacao',
          series: 3,
          repeticoes: 12,
          carga: '20 kg',
        ),
        '3 × 12 · 20 kg',
      );
      expect(
        resumoDaPrescricao(tipo: 'cardio', duracaoMinutos: 30),
        '30 min',
      );
      expect(
        resumoDaPrescricao(tipo: 'mobilidade', series: 3, duracaoSegundos: 40),
        '3 × 40 s',
      );
    });

    test('longo (detalhe do treino)', () {
      expect(
        resumoDaPrescricao(
          tipo: 'musculacao',
          series: 3,
          repeticoes: 12,
          carga: '20 kg',
          longo: true,
        ),
        '3 séries · 12 repetições · 20 kg',
      );
      expect(
        resumoDaPrescricao(tipo: 'cardio', duracaoMinutos: 30, longo: true),
        '30 minutos',
      );
      expect(
        resumoDaPrescricao(
          tipo: 'mobilidade',
          series: 3,
          duracaoSegundos: 40,
          longo: true,
        ),
        '3 séries · 40 segundos',
      );
    });

    test('o item do treino usa o resumo longo do seu tipo', () {
      const cardio = ExercicioDoTreinoAdminItem(
        idExercicio: 1,
        nome: 'Esteira',
        dificuldade: 'iniciante',
        ordem: 1,
        tipo: 'cardio',
        duracaoMinutos: 20,
      );
      expect(cardio.resumo, '20 minutos');
      expect(cardio.comoItemDaBiblioteca.tipo, 'cardio');
    });
  });

  group('AdminRepositoryHttp', () {
    test('POST /treinos manda só os campos do tipo de cada exercício', () async {
      final enviadas = <http.Request>[];
      await _repo(enviadas).criarTreinoLivre(
        nome: 'Misto',
        tipo: 'cardio',
        exercicios: const [
          (
            idExercicio: 5,
            series: 3,
            repeticoes: 10,
            carga: '20 kg',
            duracaoMinutos: null,
            duracaoSegundos: null,
          ),
          (
            idExercicio: 6,
            series: null,
            repeticoes: null,
            carga: null,
            duracaoMinutos: 30,
            duracaoSegundos: null,
          ),
          (
            idExercicio: 7,
            series: 3,
            repeticoes: null,
            carga: null,
            duracaoMinutos: null,
            duracaoSegundos: 40,
          ),
        ],
      );

      expect(jsonDecode(enviadas.single.body)['exercicios'], [
        {'id_exercicio': 5, 'series': 3, 'repeticoes': 10, 'carga': '20 kg'},
        {'id_exercicio': 6, 'duracao_minutos': 30},
        {'id_exercicio': 7, 'series': 3, 'duracao_segundos': 40},
      ]);
    });

    test('criarExercicio envia o tipo; atualizarExercicio não', () async {
      final enviadas = <http.Request>[];
      final repo = _repo(enviadas);
      const dados = NovoExercicioAdminInput(
        nome: 'Esteira',
        instrucoes: 'Corra.',
        dificuldade: 'iniciante',
        tipo: 'cardio',
      );

      await repo.criarExercicio(dados);
      expect(jsonDecode(enviadas.last.body)['tipo'], 'cardio');

      await repo.atualizarExercicio(6, dados);
      expect(enviadas.last.method, 'PATCH');
      expect(jsonDecode(enviadas.last.body), isNot(contains('tipo')));
    });

    test('lê o tipo do exercício; sem tipo na resposta, é musculação', () async {
      final enviadas = <http.Request>[];
      final itens = await _repo(
        enviadas,
        corpo: jsonEncode({
          'itens': [
            {
              'id_exercicio': 1,
              'nome': 'A',
              'dificuldade': 'iniciante',
              'tipo': 'cardio',
            },
            {'id_exercicio': 2, 'nome': 'B', 'dificuldade': 'iniciante'},
          ],
        }),
      ).buscarExercicios();
      expect(itens.map((e) => e.tipo), ['cardio', 'musculacao']);
    });

    test('lê a prescrição de cada tipo no detalhe do treino', () async {
      final enviadas = <http.Request>[];
      final treino = await _repo(
        enviadas,
        corpo: jsonEncode({
          'id_treino': 1,
          'nome': 'T',
          'tipo': 'cardio',
          'exercicios': [
            {
              'id_exercicio': 6,
              'nome': 'Esteira',
              'dificuldade': 'iniciante',
              'tipo': 'cardio',
              'ordem': 1,
              'series': null,
              'repeticoes': null,
              'carga': null,
              'duracao_minutos': 30,
              'duracao_segundos': null,
            },
            {
              'id_exercicio': 5,
              'nome': 'Supino',
              'dificuldade': 'iniciante',
              'tipo': 'musculacao',
              'ordem': 2,
              'series': 3,
              'repeticoes': 10,
              'carga': '20 kg',
              'duracao_minutos': null,
              'duracao_segundos': null,
            },
          ],
        }),
      ).buscarTreino(1);

      expect(treino.exercicios.map((e) => e.resumo), [
        '30 minutos',
        '3 séries · 10 repetições · 20 kg',
      ]);
    });
  });

  group('NovoExercicioAdminScreen: tipo', () {
    testWidgets('no cadastro, começa em Musculação e deixa escolher Cardio', (
      tester,
    ) async {
      telaGrande(tester);
      NovoExercicioAdminInput? salvo;
      await tester.pumpWidget(
        MaterialApp(home: NovoExercicioAdminScreen(onSalvar: (d) => salvo = d)),
      );

      expect(find.text('Tipo do exercício'), findsOneWidget);
      for (final r in ['Musculação', 'Cardio', 'Mobilidade']) {
        expect(find.text(r), findsOneWidget, reason: r);
      }

      await tester.enterText(find.byType(TextFormField).at(0), 'Esteira');
      await tester.enterText(find.byType(TextFormField).at(1), 'Corra.');
      await tester.tap(find.text('Salvar exercício'));
      expect(salvo?.tipo, 'musculacao');

      await tester.tap(find.text('Cardio'));
      await tester.pump();
      await tester.tap(find.text('Salvar exercício'));
      expect(salvo?.tipo, 'cardio');

      await tester.tap(find.text('Mobilidade'));
      await tester.pump();
      await tester.tap(find.text('Salvar exercício'));
      expect(salvo?.tipo, 'mobilidade');
    });

    testWidgets('na edição o tipo aparece, mas não pode ser trocado', (
      tester,
    ) async {
      telaGrande(tester);
      NovoExercicioAdminInput? salvo;
      await tester.pumpWidget(
        MaterialApp(
          home: NovoExercicioAdminScreen(
            titulo: 'Editar exercício',
            textoBotao: 'Salvar alterações',
            exercicioInicial: const NovoExercicioAdminInput(
              nome: 'Esteira',
              instrucoes: 'Corra.',
              dificuldade: 'iniciante',
              tipo: 'cardio',
            ),
            onSalvar: (d) => salvo = d,
          ),
        ),
      );

      expect(find.text('Cardio'), findsOneWidget);
      expect(find.text('Musculação'), findsNothing);
      expect(find.text('Mobilidade'), findsNothing);
      expect(
        find.text('O tipo não pode ser alterado depois de criado.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Salvar alterações'));
      expect(salvo?.tipo, 'cardio');
    });
  });

  group('biblioteca: filtro por tipo', () {
    const exercicios = [
      ExercicioBibliotecaAdminItem(
        id: 1,
        nome: 'Supino reto',
        dificuldade: 'intermediario',
      ),
      ExercicioBibliotecaAdminItem(
        id: 2,
        nome: 'Esteira',
        dificuldade: 'iniciante',
        tipo: 'cardio',
      ),
      ExercicioBibliotecaAdminItem(
        id: 3,
        nome: 'Alongamento',
        dificuldade: 'iniciante',
        tipo: 'mobilidade',
      ),
    ];

    Future<void> abrir(WidgetTester tester) async {
      telaGrande(tester);
      await tester.pumpWidget(
        const MaterialApp(
          home: BibliotecaExerciciosAdminScreen(
            estado: EstadoBibliotecaExerciciosAdmin.dados,
            exercicios: exercicios,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    // Os chips de tipo ficam no primeiro `Wrap` depois das abas.
    Finder chip(String rotulo) => find.descendant(
      of: find.byType(Wrap).at(1),
      matching: find.text(rotulo),
    );

    testWidgets('filtra por um tipo, combina e limpa', (tester) async {
      await abrir(tester);
      expect(find.text('Supino reto'), findsOneWidget);
      expect(find.text('Esteira'), findsOneWidget);

      await tester.tap(chip('Cardio'));
      await tester.pumpAndSettle();
      expect(find.text('Esteira'), findsOneWidget);
      expect(find.text('Supino reto'), findsNothing);
      expect(find.text('Alongamento'), findsNothing);

      await tester.tap(chip('Mobilidade'));
      await tester.pumpAndSettle();
      expect(find.text('Esteira'), findsOneWidget);
      expect(find.text('Alongamento'), findsOneWidget);
      expect(find.text('Supino reto'), findsNothing);

      await tester.tap(chip('Cardio'));
      await tester.tap(chip('Mobilidade'));
      await tester.pumpAndSettle();
      expect(find.text('Supino reto'), findsOneWidget);
    });

    testWidgets('combina com a dificuldade', (tester) async {
      await abrir(tester);
      await tester.tap(chip('Cardio'));
      await tester.tap(
        find.descendant(
          of: find.byType(Wrap).last,
          matching: find.text('Avançado'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Nenhum exercício encontrado para os filtros selecionados.'),
        findsOneWidget,
      );
    });
  });

  group('montar treino: formulário por tipo do exercício', () {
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

    /// O botão "Adicionar exercício" mostra um spinner enquanto a biblioteca
    /// está aberta: `pumpAndSettle` não assenta.
    Future<void> avancar(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    Future<void> escolher(WidgetTester tester, String nome) async {
      await tester.tap(find.text('Adicionar exercício'));
      await avancar(tester);
      await tester.tap(find.text(nome));
      await avancar(tester);
    }

    testWidgets('cardio pede só a duração em minutos', (tester) async {
      await abrir(tester);
      await escolher(tester, 'Esteira');

      expect(find.text('Duração (minutos)'), findsOneWidget);
      expect(find.byType(TextFormField), findsOneWidget);
      expect(find.text('Séries'), findsNothing);
      expect(find.text('Repetições'), findsNothing);
      expect(find.text('Carga'), findsNothing);

      await tester.tap(find.text('Adicionar ao treino'));
      await avancar(tester);
      expect(find.text('Informe um número maior que 0'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '30');
      await tester.tap(find.text('Adicionar ao treino'));
      await avancar(tester);
      expect(find.text('Esteira'), findsOneWidget);
      expect(find.text('30 min'), findsOneWidget);
    });

    testWidgets('mobilidade pede séries e duração em segundos', (tester) async {
      await abrir(tester);
      await escolher(tester, 'Alongamento de posterior');

      expect(find.text('Séries'), findsOneWidget);
      expect(find.text('Duração (segundos)'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.text('Repetições'), findsNothing);
      expect(find.text('Carga'), findsNothing);

      await tester.enterText(find.byType(TextFormField).at(0), '3');
      await tester.enterText(find.byType(TextFormField).at(1), '40');
      await tester.tap(find.text('Adicionar ao treino'));
      await avancar(tester);
      expect(find.text('3 × 40 s'), findsOneWidget);
    });

    testWidgets('musculação segue com séries, repetições e carga', (
      tester,
    ) async {
      await abrir(tester);
      await escolher(tester, 'Supino reto');

      expect(find.text('Séries'), findsOneWidget);
      expect(find.text('Repetições'), findsOneWidget);
      expect(find.text('Carga'), findsOneWidget);
      expect(find.text('Duração (minutos)'), findsNothing);
      expect(find.text('Duração (segundos)'), findsNothing);
    });

    testWidgets('os três tipos no mesmo treino chegam à API cada um na sua '
        'forma', (tester) async {
      await abrir(tester);
      await tester.enterText(find.byType(TextFormField).first, 'Misto');

      await escolher(tester, 'Supino reto');
      await tester.enterText(find.byType(TextFormField).at(0), '3');
      await tester.enterText(find.byType(TextFormField).at(1), '10');
      await tester.enterText(find.byType(TextFormField).at(2), '20 kg');
      await tester.tap(find.text('Adicionar ao treino'));
      await avancar(tester);

      await escolher(tester, 'Esteira');
      await tester.enterText(find.byType(TextFormField), '30');
      await tester.tap(find.text('Adicionar ao treino'));
      await avancar(tester);

      await escolher(tester, 'Alongamento de posterior');
      await tester.enterText(find.byType(TextFormField).at(0), '2');
      await tester.enterText(find.byType(TextFormField).at(1), '45');
      await tester.tap(find.text('Adicionar ao treino'));
      await avancar(tester);

      await tester.tap(find.text('Salvar treino livre'));
      await avancar(tester);

      expect(admin.criados.single, [
        (
          idExercicio: 5,
          series: 3,
          repeticoes: 10,
          carga: '20 kg',
          duracaoMinutos: null,
          duracaoSegundos: null,
        ),
        (
          idExercicio: 6,
          series: null,
          repeticoes: null,
          carga: null,
          duracaoMinutos: 30,
          duracaoSegundos: null,
        ),
        (
          idExercicio: 7,
          series: 2,
          repeticoes: null,
          carga: null,
          duracaoMinutos: null,
          duracaoSegundos: 45,
        ),
      ]);
    });
  });
}
