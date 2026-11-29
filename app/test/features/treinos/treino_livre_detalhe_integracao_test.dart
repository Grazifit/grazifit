import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/inicio/data/admin_repository.dart';
import 'package:grazifit_app/features/inicio/screens/paginas_admin.dart';
import 'package:grazifit_app/features/treinos/state/treino_livre_detalhe_admin_state.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Resposta de `GET /treinos/livres/{id}` como o backend devolve.
Map<String, dynamic> _treinoJson() => {
  'id_treino': 8,
  'id_admin': 42,
  'id_aluno': null,
  'id_professor': null,
  'nome': 'Full body',
  'tipo': 'resistencia',
  'exercicios': [
    {
      'id_exercicio': 63,
      'nome': 'Supino reto',
      'dificuldade': 'intermediario',
      'ordem': 1,
      'series': 3,
      'repeticoes': 10,
      'carga': '20 kg',
    },
    {
      'id_exercicio': 9,
      'nome': 'Agachamento',
      'dificuldade': 'iniciante',
      'ordem': 2,
      'series': 4,
      'repeticoes': 8,
      'carga': 'peso do corpo',
    },
  ],
};

class _AdminFalso implements AdminRepository {
  _AdminFalso({this.erro});

  final ApiException? erro;

  @override
  Future<TreinoLivreDetalheAdminData> buscarTreinoLivre(int id) async {
    if (erro != null) throw erro!;
    return TreinoLivreDetalheAdminData(
      id: id,
      nome: 'Full body',
      tipo: 'resistencia',
      exercicios: const [
        ExercicioDoTreinoAdminItem(
          idExercicio: 63,
          nome: 'Supino reto',
          dificuldade: 'intermediario',
          ordem: 1,
          series: 3,
          repeticoes: 10,
          carga: '20 kg',
        ),
        ExercicioDoTreinoAdminItem(
          idExercicio: 9,
          nome: 'Agachamento',
          dificuldade: 'iniciante',
          ordem: 2,
          series: 4,
          repeticoes: 8,
          carga: 'peso do corpo',
        ),
      ],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('AdminRepositoryHttp.buscarTreinoLivre', () {
    test(
      'GET /treinos/livres/{id} e monta o detalhe na ordem do servidor',
      () async {
        final enviadas = <http.Request>[];
        final api = ApiClient(
          baseUrl: 'http://api.teste',
          client: MockClient((request) async {
            enviadas.add(request);
            return http.Response(jsonEncode(_treinoJson()), 200);
          }),
        );

        final treino = await AdminRepositoryHttp(api).buscarTreinoLivre(8);

        expect(enviadas.single.method, 'GET');
        expect(enviadas.single.url.path, '/treinos/livres/8');
        expect(treino.id, 8);
        expect(treino.nome, 'Full body');
        expect(treino.tipoExibicao, 'Resistência');
        expect(treino.exercicios.map((e) => e.nome), [
          'Supino reto',
          'Agachamento',
        ]);
        expect(treino.exercicios.map((e) => e.ordem), [1, 2]);
        expect(treino.exercicios.first.idExercicio, 63);
        expect(treino.exercicios.first.dificuldade, 'intermediario');
        expect(treino.exercicios.last.carga, 'peso do corpo');
      },
    );

    test('treino sem exercicios devolve lista vazia', () async {
      final api = ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({..._treinoJson(), 'exercicios': <Object>[]}),
            200,
          ),
        ),
      );

      final treino = await AdminRepositoryHttp(api).buscarTreinoLivre(8);

      expect(treino.exercicios, isEmpty);
    });

    test(
      '404 (treino personalizado ou inexistente) sobe como ApiException',
      () async {
        final api = ApiClient(
          baseUrl: 'http://api.teste',
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'codigo': 'REGISTRO_NAO_ENCONTRADO',
                'mensagem': 'Treino nao encontrado.',
              }),
              404,
            ),
          ),
        );

        await expectLater(
          AdminRepositoryHttp(api).buscarTreinoLivre(8),
          throwsA(
            isA<ApiException>()
                .having((e) => e.status, 'status', 404)
                .having((e) => e.pendente, 'pendente', isFalse),
          ),
        );
      },
    );
  });

  group('PaginaTreinoLivreDetalheAdmin', () {
    Future<void> abrir(WidgetTester tester, _AdminFalso admin) async {
      Repositorios.admin = admin;
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: PaginaTreinoLivreDetalheAdmin(id: 8)),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('mostra o treino e os exercicios com nome e series', (
      tester,
    ) async {
      await abrir(tester, _AdminFalso());

      expect(find.text('Full body'), findsOneWidget);
      expect(find.text('Resistência'), findsOneWidget);
      expect(find.text('Supino reto'), findsOneWidget);
      expect(find.text('Agachamento'), findsOneWidget);
      expect(find.text('3 séries · 10 repetições · 20 kg'), findsOneWidget);
      expect(
        find.text('4 séries · 8 repetições · peso do corpo'),
        findsOneWidget,
      );
      expect(find.text('Não foi possível carregar o treino.'), findsNothing);
    });

    testWidgets('treino nao encontrado mostra o aviso e nao quebra', (
      tester,
    ) async {
      await abrir(
        tester,
        _AdminFalso(
          erro: const ApiException(
            statusCode: 404,
            codigo: 'REGISTRO_NAO_ENCONTRADO',
          ),
        ),
      );

      expect(find.text('Supino reto'), findsNothing);
      expect(find.text('Tentar novamente'), findsOneWidget);
    });
  });
}
