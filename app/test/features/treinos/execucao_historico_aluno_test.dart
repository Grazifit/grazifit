import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/design_system/components/barra_abas_animada.dart';
import 'package:grazifit_app/core/design_system/components/barra_navegacao_admin.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/core/routing/aluno_shell_screen.dart';
import 'package:grazifit_app/features/avaliacoes/screens/avaliacao_fisica_screen.dart';
import 'package:grazifit_app/features/pessoas/data/perfil_aluno.dart';
import 'package:grazifit_app/features/pessoas/data/perfil_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/editar_perfil_aluno.dart';
import 'package:grazifit_app/features/treinos/data/treinos_repository_http.dart';
import 'package:grazifit_app/features/treinos/screens/tela_treino_aluno.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _treino = {
  'id_treino': 17,
  'id_aluno': 5,
  'id_admin': null,
  'id_professor': 2,
  'professor_nome': 'Carla Dias',
  'nome': 'Treino A',
  'tipo': 'forca',
  'exercicios': [
    {
      'id_exercicio': 2,
      'tipo': 'musculacao',
      'nome': 'Agachamento',
      'series': 3,
      'repeticoes': 12,
      'carga': 'peso do corpo',
    },
  ],
};

TreinosRepositoryHttp _repo(
  List<http.Request> enviadas, {
  http.Response Function(http.Request)? resposta,
}) => TreinosRepositoryHttp(
  ApiClient(
    baseUrl: 'http://api.teste',
    token: () => 'token-do-aluno',
    client: MockClient((pedido) async {
      enviadas.add(pedido);
      if (resposta != null) return resposta(pedido);
      return switch ((pedido.method, pedido.url.path)) {
        ('GET', '/treinos') => http.Response(
          jsonEncode({
            'itens': [_treino],
            'total': 1,
          }),
          200,
        ),
        ('GET', '/treinos/17') => http.Response(jsonEncode(_treino), 200),
        ('POST', '/treinos/17/execucoes') => http.Response(
          jsonEncode({
            'id_historico': 1,
            'id_treino': 17,
            'treino_nome': 'Treino A',
            'data_execucao': '2026-12-01',
            'status': true,
          }),
          201,
        ),
        ('GET', '/treinos/historico') => http.Response(
          jsonEncode({
            'itens': [
              {
                'id_historico': 9,
                'id_treino': 17,
                'treino_nome': 'Treino A',
                'data_execucao': '2026-12-01',
                'status': true,
              },
              {
                'id_historico': 8,
                'id_treino': 31,
                'treino_nome': 'Circuito aberto',
                'data_execucao': '2026-11-28',
                'status': true,
              },
            ],
            'total': 2,
          }),
          200,
        ),
        _ => throw StateError('Rota inesperada: ${pedido.method} ${pedido.url}'),
      };
    }),
  ),
);

Future<void> _abrirTreinos(WidgetTester tester, TreinosRepositoryHttp repo) async {
  tester.view.physicalSize = const Size(430, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  Repositorios.treinos = repo;
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        home: TelaTreinosAluno(
          repository: repo,
          mostrarNavegacaoInferior: false,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('TreinosRepositoryHttp', () {
    test('confirmarExecucao faz POST /treinos/{id}/execucoes', () async {
      final enviadas = <http.Request>[];
      await _repo(enviadas).confirmarExecucao('17');

      final pedido = enviadas.single;
      expect(pedido.method, 'POST');
      expect(pedido.url.path, '/treinos/17/execucoes');
      expect(pedido.headers['authorization'], 'Bearer token-do-aluno');
    });

    test('buscarHistorico lê todas as páginas e mapeia os campos', () async {
      final enviadas = <http.Request>[];
      final repo = _repo(
        enviadas,
        resposta: (pedido) {
          final offset = pedido.url.queryParameters['offset'];
          return http.Response(
            jsonEncode({
              'itens': [
                {
                  'id_historico': offset == '0' ? 2 : 1,
                  'id_treino': 17,
                  'treino_nome': offset == '0' ? 'Treino A' : 'Treino B',
                  'data_execucao': '2026-12-0${offset == '0' ? 2 : 1}',
                  'status': offset == '0',
                },
              ],
              'total': 2,
            }),
            200,
          );
        },
      );

      final historico = await repo.buscarHistorico();

      expect(historico.total, 2);
      expect(historico.execucoes.map((e) => e.treino), ['Treino A', 'Treino B']);
      expect(historico.execucoes.map((e) => e.data), [
        '2026-12-02',
        '2026-12-01',
      ]);
      expect(historico.execucoes.map((e) => e.concluido), [true, false]);
      expect(
        enviadas.map((p) => p.url.queryParameters['offset']),
        ['0', '1'],
      );
      expect(enviadas.first.url.path, '/treinos/historico');
    });

    test('histórico vazio', () async {
      final historico = await _repo(
        [],
        resposta: (_) =>
            http.Response(jsonEncode({'itens': [], 'total': 0}), 200),
      ).buscarHistorico();
      expect(historico.total, 0);
      expect(historico.execucoes, isEmpty);
    });

    test('resposta fora do formato vira RESPOSTA_INVALIDA', () async {
      final repo = _repo(
        [],
        resposta: (_) => http.Response(
          jsonEncode({
            'itens': [
              {'treino_nome': 1},
            ],
            'total': 1,
          }),
          200,
        ),
      );
      await expectLater(
        repo.buscarHistorico(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.codigo,
            'codigo',
            'RESPOSTA_INVALIDA',
          ),
        ),
      );
    });
  });

  group('Confirmar execução', () {
    testWidgets('envia ao backend, avisa e volta para a lista', (tester) async {
      final enviadas = <http.Request>[];
      await _abrirTreinos(tester, _repo(enviadas));

      await tester.tap(find.text('Treino A'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar execução'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        enviadas.where((p) => p.method == 'POST').map((p) => p.url.path),
        ['/treinos/17/execucoes'],
      );
      expect(find.text('Execução confirmada!'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Confirmar execução'), findsNothing);
      expect(find.text('Histórico de treinos'), findsOneWidget);
    });

    testWidgets('se o backend recusar, avisa e continua no treino', (
      tester,
    ) async {
      final enviadas = <http.Request>[];
      final repo = _repo(
        enviadas,
        resposta: (pedido) {
          if (pedido.method == 'POST') {
            return http.Response(
              jsonEncode({
                'codigo': 'ACESSO_NEGADO',
                'mensagem': 'Acesso negado.',
              }),
              403,
            );
          }
          return pedido.url.path == '/treinos'
              ? http.Response(
                  jsonEncode({
                    'itens': [_treino],
                    'total': 1,
                  }),
                  200,
                )
              : http.Response(jsonEncode(_treino), 200);
        },
      );
      await _abrirTreinos(tester, repo);

      await tester.tap(find.text('Treino A'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar execução'));
      await tester.pumpAndSettle();

      expect(
        find.text('Não foi possível confirmar. Tente novamente.'),
        findsOneWidget,
      );
      expect(find.text('Confirmar execução'), findsOneWidget);
    });
  });

  group('Histórico de treinos do aluno', () {
    testWidgets('"Abrir" mostra as execuções e o total', (tester) async {
      final enviadas = <http.Request>[];
      await _abrirTreinos(tester, _repo(enviadas));

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      expect(find.text('2 execuções nos últimos 30 dias'), findsOneWidget);
      expect(find.text('Treino A  ·  01/12'), findsOneWidget);
      expect(find.text('Circuito aberto  ·  28/11'), findsOneWidget);
      expect(find.text('Concluído'), findsNWidgets(2));
      expect(
        enviadas.where((p) => p.url.path == '/treinos/historico'),
        hasLength(1),
      );
    });

    testWidgets('sem execuções mostra o aviso', (tester) async {
      final repo = _repo(
        [],
        resposta: (pedido) => switch (pedido.url.path) {
          '/treinos/historico' => http.Response(
            jsonEncode({'itens': [], 'total': 0}),
            200,
          ),
          _ => http.Response(jsonEncode({'itens': [], 'total': 0}), 200),
        },
      );
      await _abrirTreinos(tester, repo);

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      expect(
        find.text('Nenhuma execução nos últimos 30 dias.'),
        findsOneWidget,
      );
    });
  });

  group('Editar perfil: avaliação física', () {
    testWidgets('"Abrir" leva à tela de avaliação física', (tester) async {
      tester.view.physicalSize = const Size(430, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: EditarPerfilAlunoScreen(
              perfil: const PerfilAluno(
                nome: 'Ana Beatriz Ramos',
                desde: '12/03/2025',
                email: 'ana.ramos@exemplo.com',
                telefone: '45990000000',
                cpf: '52998224725',
                nascimento: '14/07/1996',
              ),
              repository: _PerfilFalso(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AvaliacaoFisicaScreen), findsNothing);
      await tester.ensureVisible(find.text('Avaliação física'));
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      expect(find.byType(AvaliacaoFisicaScreen), findsOneWidget);
    });
  });

  group('Rodapé do aluno', () {
    testWidgets('usa a mesma cor do rodapé do admin', (tester) async {
      Repositorios.inicializar(
        ApiClient(
          baseUrl: 'http://api.teste',
          client: MockClient(
            (_) async =>
                http.Response(jsonEncode({'itens': [], 'total': 0}), 200),
          ),
        ),
        idUsuario: () => 1,
        aoSair: () {},
      );
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: AlunoShellScreen())),
      );
      await tester.pump();

      final barra = tester.widget<BarraAbasAnimada>(
        find.byType(BarraAbasAnimada),
      );
      expect(barra.cor, BarraNavegacaoAdmin.cor);
      expect(barra.cor, const Color(0xFF005B50));
    });
  });
}

class _PerfilFalso implements PerfilRepository {
  @override
  Future<PerfilAluno> buscarPerfil() => throw UnimplementedError();

  @override
  Future<void> atualizarPerfil({
    required String telefone,
    Map<String, dynamic>? endereco,
    bool removerEndereco = false,
    String? restricaoMedica,
    String? observacaoSaude,
  }) async {}

  @override
  Future<void> atualizarSaude({
    required String restricaoMedica,
    required String observacaoSaude,
  }) async {}

  @override
  Future<void> sair() async {}
}
