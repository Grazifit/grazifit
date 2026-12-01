import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/dialogo_confirmacao.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/features/aulas/data/aula_avulsa_admin_data.dart';
import 'package:grazifit_app/features/avaliacoes/screens/avaliacao_fisica_professor_screen.dart';
import 'package:grazifit_app/features/pessoas/data/usuarios_admin_data.dart';
import 'package:grazifit_app/features/pessoas/screens/tela_usuarios_admin.dart';
import 'package:grazifit_app/features/vinculos/data/vinculos_repository.dart';
import 'package:grazifit_app/features/vinculos/screens/aluno_detalhe_screen.dart';
import 'package:grazifit_app/features/vinculos/screens/alunos_inativos_screen.dart';
import 'package:grazifit_app/features/vinculos/screens/meus_alunos_screen.dart';
import 'package:grazifit_app/features/vinculos/screens/novo_vinculo_screen.dart';
import 'package:grazifit_app/features/vinculos/screens/vinculos_admin_screen.dart';
import 'package:grazifit_app/features/vinculos/state/vinculos_providers.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared/dtos/vinculo_dto.dart';

import 'vinculos_repository_test.dart' show vinculoJson;

VinculoDto _vinculo(int id, String aluno, {bool ativo = true}) =>
    VinculoDto.fromJson(
      vinculoJson(id, aluno, idAluno: id + 100, ativo: ativo),
    );

/// Repositório falso: devolve listas fixas e registra as chamadas.
class _RepositorioFalso implements VinculosRepository {
  _RepositorioFalso({this.ativos = const [], this.totalAtivos});

  final List<VinculoDto> ativos;
  final int? totalAtivos;
  final consultas =
      <({StatusVinculo? status, String busca, int limit, int offset})>[];
  final encerrados = <int>[];
  final criados = <({int idAluno, int? idProfessor})>[];

  @override
  Future<PaginaVinculos<VinculoDto>> listar({
    StatusVinculo? status,
    String busca = '',
    int limit = 20,
    int offset = 0,
  }) async {
    consultas.add((status: status, busca: busca, limit: limit, offset: offset));
    if (status == StatusVinculo.encerrado) {
      return PaginaVinculos(
        itens: [_vinculo(50, 'Davi Souza', ativo: false)],
        total: 1,
      );
    }
    return PaginaVinculos(itens: ativos, total: totalAtivos ?? ativos.length);
  }

  @override
  Future<List<VinculoDto>> listarMeusAlunos({String busca = ''}) async =>
      ativos;

  @override
  Future<VinculoDto> criar({required int idAluno, int? idProfessor}) async {
    criados.add((idAluno: idAluno, idProfessor: idProfessor));
    return _vinculo(60, 'Carla Nunes');
  }

  @override
  Future<VinculoDto> encerrar(int idVinculo) async {
    encerrados.add(idVinculo);
    return _vinculo(idVinculo, 'Ana Lima', ativo: false);
  }

  @override
  Future<PaginaVinculos<AlunoDisponivelDto>> disponiveis({
    String busca = '',
    int limit = 20,
    int offset = 0,
  }) async => const PaginaVinculos(
    itens: [AlunoDisponivelDto(idAluno: 9, nome: 'Carla Nunes')],
    total: 1,
  );

  @override
  Future<List<AlunoInativoDto>> listarInativos() async => const [
    AlunoInativoDto(idAluno: 1, nome: 'Ana Lima', diasSemAcesso: null),
    AlunoInativoDto(idAluno: 2, nome: 'Bruno Reis', diasSemAcesso: 45),
  ];

  @override
  Future<AlunoVinculadoDto> detalhe(int idAluno) async =>
      const AlunoVinculadoDto(
        idAluno: 5,
        nome: 'Ana Lima',
        restricaoMedica: 'Asma leve',
        observacaoSaude: 'Evitar impacto no joelho',
        vinculoDesde: '2026-03-10',
        ultimaAvaliacao: '2026-11-02',
        imc: 24.5,
        ultimoPeso: 70.5,
        ultimaAltura: 1.7,
      );
}

void _telaAlta(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _abrir(
  WidgetTester tester,
  Widget tela, {
  List<Override> overrides = const [],
}) async {
  _telaAlta(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(home: tela),
    ),
  );
  await tester.pumpAndSettle();
}

ApiClient _api(
  List<http.Request> pedidos,
  http.Response Function(http.Request) responder,
) => ApiClient(
  baseUrl: 'http://api.teste',
  client: MockClient((request) async {
    pedidos.add(request);
    return responder(request);
  }),
);

http.Response _json(Object corpo, [int status = 200]) => http.Response(
  jsonEncode(corpo),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Finder _botaoDoDialogo(String texto) => find.descendant(
  of: find.byKey(chaveDialogoConfirmacao),
  matching: find.text(texto),
);

void main() {
  group('Meus alunos (professor)', () {
    late List<http.Request> pedidos;
    late http.Response Function() respostaCriar;

    http.Response responder(http.Request r) {
      if (r.method == 'POST' && r.url.path == '/vinculos') {
        return respostaCriar();
      }
      if (r.url.path == '/vinculos/disponiveis') {
        return _json({
          'itens': [
            {'id_aluno': 9, 'nome': 'Carla Nunes'},
          ],
          'limit': 20,
          'offset': 0,
          'total': 1,
        });
      }
      return _json({
        'itens': [
          vinculoJson(1, 'Ana Lima', ultimaAvaliacao: '2026-11-02'),
          vinculoJson(2, 'Bruno Reis'),
        ],
        'limit': 100,
        'offset': 0,
        'total': 2,
      });
    }

    Future<void> abrir(WidgetTester tester) => _abrir(
      tester,
      const MeusAlunosScreen(mostrarNavegacaoInferior: false),
      overrides: [
        apiClientProvider.overrideWithValue(_api(pedidos, responder)),
      ],
    );

    List<http.Request> listagens() => pedidos
        .where((p) => p.method == 'GET' && p.url.path == '/vinculos')
        .toList();

    setUp(() {
      pedidos = [];
      respostaCriar = () => _json(vinculoJson(3, 'Carla Nunes'), 201);
    });

    testWidgets('lista o que a API devolve e pede só os vínculos ativos', (
      tester,
    ) async {
      await abrir(tester);

      expect(find.text('Ana Lima'), findsOneWidget);
      expect(find.text('Última avaliação em 02/11/2026'), findsOneWidget);
      expect(find.text('Bruno Reis'), findsOneWidget);
      expect(find.text('Sem avaliação registrada'), findsOneWidget);
      expect(find.text('2 alunos com vínculo ativo'), findsOneWidget);
      expect(listagens().single.url.queryParameters['status'], 'ativo');
    });

    testWidgets('a busca vai ao servidor com status=ativo', (tester) async {
      await abrir(tester);

      await tester.enterText(find.byType(TextField).first, 'Ana');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      final ultima = listagens().last.url.queryParameters;
      expect(ultima['busca'], 'ana');
      expect(ultima['status'], 'ativo');
    });

    testWidgets('vincular aluno confirma, envia POST só com id_aluno e '
        'recarrega a lista', (tester) async {
      await abrir(tester);

      await tester.tap(find.text('Vincular aluno'));
      await tester.pumpAndSettle();
      expect(find.byType(NovoVinculoScreen), findsOneWidget);

      await tester.tap(find.text('Carla Nunes'));
      await tester.pump();
      await tester.tap(find.text('Vincular'));
      await tester.pumpAndSettle();
      expect(find.text('Vincular aluno?'), findsOneWidget);

      await tester.tap(_botaoDoDialogo('Vincular'));
      await tester.pumpAndSettle();

      final post = pedidos.singleWhere((p) => p.method == 'POST');
      expect(jsonDecode(post.body), {'id_aluno': 9});
      expect(find.byType(NovoVinculoScreen), findsNothing);
      expect(find.text('Aluno vinculado.'), findsOneWidget);
      expect(listagens(), hasLength(2));
    });

    testWidgets('aluno já vinculado mostra o texto de VINCULO_JA_ATIVO', (
      tester,
    ) async {
      respostaCriar = () => _json({
        'codigo': 'VINCULO_JA_ATIVO',
        'mensagem': 'x',
        'campo': 'id_aluno',
      }, 409);
      await abrir(tester);

      await tester.tap(find.text('Vincular aluno'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Carla Nunes'));
      await tester.pump();
      await tester.tap(find.text('Vincular'));
      await tester.pumpAndSettle();
      await tester.tap(_botaoDoDialogo('Vincular'));
      await tester.pumpAndSettle();

      expect(
        find.text('Este aluno já tem um professor vinculado.'),
        findsOneWidget,
      );
      expect(find.byType(NovoVinculoScreen), findsOneWidget);
    });

    testWidgets('Voltar no diálogo não cria o vínculo', (tester) async {
      await abrir(tester);

      await tester.tap(find.text('Vincular aluno'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Carla Nunes'));
      await tester.pump();
      await tester.tap(find.text('Vincular'));
      await tester.pumpAndSettle();
      await tester.tap(_botaoDoDialogo('Voltar'));
      await tester.pumpAndSettle();

      expect(pedidos.where((p) => p.method == 'POST'), isEmpty);
    });
  });

  group('Vínculos (admin)', () {
    testWidgets('encerrar só chama a API depois de confirmar', (tester) async {
      final repo = _RepositorioFalso(ativos: [_vinculo(7, 'Ana Lima')]);
      await _abrir(
        tester,
        const VinculosAdminScreen(),
        overrides: [vinculosRepositoryProvider.overrideWithValue(repo)],
      );

      expect(find.text('Ana Lima'), findsOneWidget);
      expect(find.text('Marina Alves · desde 10/03/2026'), findsOneWidget);

      await tester.tap(find.text('Encerrar'));
      await tester.pumpAndSettle();
      expect(find.text('Encerrar o vínculo?'), findsOneWidget);
      await tester.tap(_botaoDoDialogo('Voltar'));
      await tester.pumpAndSettle();
      expect(repo.encerrados, isEmpty);

      await tester.tap(find.text('Encerrar'));
      await tester.pumpAndSettle();
      await tester.tap(_botaoDoDialogo('Encerrar'));
      await tester.pumpAndSettle();

      expect(repo.encerrados, [7]);
      expect(find.text('Vínculo encerrado.'), findsOneWidget);
    });

    testWidgets('filtro Encerrados e busca vão ao servidor', (tester) async {
      final repo = _RepositorioFalso(ativos: [_vinculo(7, 'Ana Lima')]);
      await _abrir(
        tester,
        const VinculosAdminScreen(),
        overrides: [vinculosRepositoryProvider.overrideWithValue(repo)],
      );

      await tester.tap(find.text('Encerrados'));
      await tester.pumpAndSettle();
      expect(repo.consultas.last.status, StatusVinculo.encerrado);
      expect(find.text('Davi Souza'), findsOneWidget);
      expect(
        find.text('Marina Alves · encerrado em 30/11/2026'),
        findsOneWidget,
      );
      expect(find.text('Encerrar'), findsNothing);

      await tester.enterText(find.byType(TextField), 'mar');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(repo.consultas.last.busca, 'mar');
      expect(repo.consultas.last.status, StatusVinculo.encerrado);
    });

    testWidgets('pagina com o mesmo tamanho e componente da lista de alunos', (
      tester,
    ) async {
      final repo = _RepositorioFalso(
        ativos: [for (var i = 1; i <= 10; i++) _vinculo(i, 'Aluno $i')],
        totalAtivos: 25,
      );
      await _abrir(
        tester,
        const VinculosAdminScreen(),
        overrides: [vinculosRepositoryProvider.overrideWithValue(repo)],
      );

      expect(find.byType(PaginacaoUsuariosAdmin), findsOneWidget);
      expect(repo.consultas.last.limit, tamanhoPaginaUsuariosAdmin);

      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(repo.consultas.last.offset, tamanhoPaginaUsuariosAdmin);
    });

    testWidgets('novo vínculo envia o aluno e o professor escolhidos', (
      tester,
    ) async {
      final repo = _RepositorioFalso();
      await _abrir(
        tester,
        const VinculosAdminScreen(),
        overrides: [
          vinculosRepositoryProvider.overrideWithValue(repo),
          professoresAtivosVinculoProvider.overrideWith(
            (ref) async => const [
              ProfessorAulaAvulsaOpcao(id: 4, nome: 'Marina Alves'),
            ],
          ),
        ],
      );
      expect(find.text('Nenhum vínculo ativo.'), findsOneWidget);

      await tester.tap(find.text('Novo vínculo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Carla Nunes'));
      await tester.tap(find.text('Marina Alves'));
      await tester.pump();
      await tester.tap(find.text('Vincular'));
      await tester.pumpAndSettle();
      expect(find.text('Criar o vínculo?'), findsOneWidget);
      await tester.tap(_botaoDoDialogo('Vincular'));
      await tester.pumpAndSettle();

      expect(repo.criados.single, (idAluno: 9, idProfessor: 4));
      expect(find.text('Vínculo criado.'), findsOneWidget);
    });
  });

  group('Usuários (admin)', () {
    testWidgets('subtítulo do aluno mostra a situação e o professor', (
      tester,
    ) async {
      _telaAlta(tester);
      await tester.pumpWidget(
        const MaterialApp(
          home: TelaUsuariosAdmin(
            estado: EstadoUsuariosAdmin.dados,
            dados: UsuariosAdminData(
              alunos: [
                UsuarioAdminData(
                  id: 1,
                  nome: 'Ana Lima',
                  ativo: true,
                  complemento: 'Marina Alves',
                ),
                UsuarioAdminData(
                  id: 2,
                  nome: 'Bruno Reis',
                  ativo: true,
                  complemento: '',
                ),
              ],
              professores: [],
            ),
          ),
        ),
      );

      expect(find.text('Ativo · Marina Alves'), findsOneWidget);
      expect(find.text('Ativo'), findsWidgets);
    });

    testWidgets('chip Vínculos na aba Professores abre a tela de vínculos com '
        'dados reais', (tester) async {
      final repo = _RepositorioFalso(ativos: [_vinculo(7, 'Ana Lima')]);
      await _abrir(
        tester,
        const TelaUsuariosAdmin(estado: EstadoUsuariosAdmin.dados),
        overrides: [vinculosRepositoryProvider.overrideWithValue(repo)],
      );

      expect(find.text('Vínculos'), findsNothing);
      await tester.tap(find.text('Professores'));
      await tester.pump();
      await tester.tap(find.text('Vínculos'));
      await tester.pumpAndSettle();

      expect(find.byType(VinculosAdminScreen), findsOneWidget);
      expect(find.text('Ana Lima'), findsOneWidget);
      expect(repo.consultas.single.status, StatusVinculo.ativo);
    });
  });

  testWidgets('detalhe mostra vínculo e saúde só leitura, sem contadores de '
      'treino', (tester) async {
    await _abrir(
      tester,
      const AlunoDetalheScreen(idAluno: 5),
      overrides: [
        vinculosRepositoryProvider.overrideWithValue(_RepositorioFalso()),
      ],
    );

    expect(find.text('Vínculo ativo desde 10/03/2026'), findsOneWidget);
    expect(find.text('Asma leve\n\nEvitar impacto no joelho'), findsOneWidget);
    expect(find.byType(EditableText), findsNothing);
    expect(find.text('Treinos do aluno'), findsOneWidget);
    expect(find.text('Histórico de treinos'), findsOneWidget);
    expect(find.textContaining('treinos personalizados'), findsNothing);
    expect(find.textContaining('execuções'), findsNothing);
    expect(find.text('Última em 02/11/2026 · IMC 24,5'), findsOneWidget);
  });

  testWidgets('inativos mostra "Nunca acessou" quando não há acesso', (
    tester,
  ) async {
    await _abrir(
      tester,
      const AlunosInativosScreen(),
      overrides: [
        vinculosRepositoryProvider.overrideWithValue(_RepositorioFalso()),
      ],
    );

    expect(find.text('Nunca acessou'), findsOneWidget);
    expect(find.text('45 dias sem acesso'), findsOneWidget);
  });

  testWidgets('avaliação do professor lê a atual e salva a de hoje', (
    tester,
  ) async {
    final pedidos = <http.Request>[];
    final api = _api(pedidos, (r) {
      if (r.url.path == '/aluno/5/avaliacoes/atual') {
        return _json({
          'data_avaliacao': '2026-10-01',
          'peso': 70.5,
          'altura': 1.68,
          'imc': 24.98,
          'observacao': null,
        });
      }
      if (r.url.path == '/aluno/5/avaliacoes/hoje') {
        return _json({
          'data_avaliacao': '2026-11-30',
          'peso': 72.3,
          'altura': 1.68,
          'imc': 25.62,
          'observacao': 'Bom ritmo',
        });
      }
      return _json({
        'id_aluno': 5,
        'nome': 'Ana Lima',
        'restricao_medica': null,
        'observacao_saude': null,
        'vinculo_desde': '2026-03-10',
        'ultima_avaliacao': '2026-10-01',
        'imc': 24.98,
        'ultimo_peso': 70.5,
        'ultima_altura': 1.68,
      });
    });
    _telaAlta(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const AvaliacaoFisicaProfessorScreen(idAluno: 5),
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

    expect(find.text('Ana Lima'), findsOneWidget);
    expect(find.text('70,5'), findsOneWidget);
    expect(find.text('1,68'), findsOneWidget);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), '72,3');
    await tester.enterText(campos.at(3), 'Bom ritmo');
    await tester.tap(find.text('Atualizar avaliação'));
    await tester.pumpAndSettle();

    final post = pedidos.singleWhere((p) => p.method == 'POST');
    expect(post.url.path, '/aluno/5/avaliacoes/hoje');
    expect(jsonDecode(post.body), {
      'peso': 72.3,
      'altura': 1.68,
      'observacao': 'Bom ritmo',
    });
    expect(find.byType(AvaliacaoFisicaProfessorScreen), findsNothing);
    expect(find.text('Avaliação salva.'), findsOneWidget);
  });
}
