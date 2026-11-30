import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/design_system/components/barra_navegacao_admin.dart';
import 'package:grazifit_app/core/design_system/components/campo_selecao.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/exercicios/screens/biblioteca_exercicios_admin_screen.dart';
import 'package:grazifit_app/features/exercicios/state/biblioteca_exercicios_admin_state.dart';
import 'package:grazifit_app/features/inicio/data/admin_repository.dart';
import 'package:grazifit_app/features/inicio/screens/paginas_admin.dart';
import 'package:grazifit_app/features/treinos/screens/montar_treino_livre_admin_screen.dart';
import 'package:grazifit_app/features/treinos/screens/pagina_montar_treino_personalizado_admin.dart';
import 'package:grazifit_app/features/treinos/screens/selecao_pessoa_admin_screen.dart';
import 'package:grazifit_app/features/treinos/screens/treinos_personalizados_admin_screen.dart';
import 'package:grazifit_app/features/treinos/state/treino_livre_detalhe_admin_state.dart';
import 'package:grazifit_app/features/treinos/state/treinos_livres_admin_state.dart';
import 'package:grazifit_app/features/treinos/state/treinos_personalizados_admin_state.dart';
import 'package:grazifit_app/features/treinos/widgets/abas_treinos_admin.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _ana = PessoaAdminItem(id: 1, nome: 'Ana Lima');
const _bruno = PessoaAdminItem(id: 2, nome: 'Bruno Costa');
const _carla = PessoaAdminItem(id: 10, nome: 'Prof. Carla');
const _diego = PessoaAdminItem(id: 11, nome: 'Prof. Diego');

const _supino = ExercicioDoTreinoAdminItem(
  idExercicio: 5,
  nome: 'Supino reto',
  dificuldade: 'intermediario',
  ordem: 1,
  series: 3,
  repeticoes: 10,
  carga: '20 kg',
);

class _Atualizacao {
  _Atualizacao(
    this.id,
    this.nome,
    this.tipo,
    this.idAluno,
    this.idProfessor,
    this.exercicios,
  );

  final int id;
  final String nome;
  final String? tipo;
  final int idAluno;
  final int idProfessor;
  final List<ExercicioDoTreinoLivre> exercicios;
}

class _AdminFalso implements AdminRepository {
  _AdminFalso({this.erroAoExcluir});

  final ApiException? erroAoExcluir;

  var _nome = 'Treino da Ana';
  var _aluno = _ana;
  var _professor = _carla;
  final _exercicios = const [_supino];
  var _excluido = false;

  final criados =
      <
        ({
          String nome,
          String tipo,
          int idAluno,
          int idProfessor,
          List<ExercicioDoTreinoLivre> exercicios,
        })
      >[];
  final atualizacoes = <_Atualizacao>[];
  final exclusoes = <int>[];

  @override
  Future<List<TreinoPersonalizadoAdminItem>>
  buscarTreinosPersonalizados() async => [
    if (!_excluido)
      TreinoPersonalizadoAdminItem(
        id: 8,
        nome: _nome,
        tipo: 'cardio',
        alunoNome: _aluno.nome,
        professorNome: _professor.nome,
      ),
    for (var i = 0; i < criados.length; i++)
      TreinoPersonalizadoAdminItem(
        id: 100 + i,
        nome: criados[i].nome,
        tipo: criados[i].tipo,
        alunoNome: criados[i].idAluno == _ana.id ? _ana.nome : _bruno.nome,
        professorNome: criados[i].idProfessor == _carla.id
            ? _carla.nome
            : _diego.nome,
      ),
  ];

  @override
  Future<TreinoLivreDetalheAdminData> buscarTreino(int id) async =>
      TreinoLivreDetalheAdminData(
        id: id,
        nome: _nome,
        tipo: 'cardio',
        idAluno: _aluno.id,
        idProfessor: _professor.id,
        alunoNome: _aluno.nome,
        professorNome: _professor.nome,
        exercicios: _exercicios,
      );

  @override
  Future<List<PessoaAdminItem>> buscarAlunosParaSelecao() async => const [
    _ana,
    _bruno,
  ];

  @override
  Future<List<PessoaAdminItem>> buscarProfessoresParaSelecao() async => const [
    _carla,
    _diego,
  ];

  @override
  Future<List<ExercicioBibliotecaAdminItem>> buscarExercicios() async => const [
    ExercicioBibliotecaAdminItem(
      id: 20,
      nome: 'Remada curvada',
      dificuldade: 'avancado',
    ),
  ];

  @override
  Future<List<TreinoLivreAdminItem>> buscarTreinosLivres() async => [];

  @override
  Future<void> criarTreinoPersonalizado({
    required String nome,
    required String tipo,
    required int idAluno,
    required int idProfessor,
    required List<ExercicioDoTreinoLivre> exercicios,
  }) async {
    criados.add((
      nome: nome,
      tipo: tipo,
      idAluno: idAluno,
      idProfessor: idProfessor,
      exercicios: exercicios,
    ));
  }

  @override
  Future<void> atualizarTreinoPersonalizado(
    int id, {
    required String nome,
    String? tipo,
    required int idAluno,
    required int idProfessor,
    required List<ExercicioDoTreinoLivre> exercicios,
  }) async {
    atualizacoes.add(
      _Atualizacao(id, nome, tipo, idAluno, idProfessor, exercicios),
    );
    _nome = nome;
    _aluno = idAluno == _ana.id ? _ana : _bruno;
    _professor = idProfessor == _carla.id ? _carla : _diego;
  }

  @override
  Future<void> excluirTreinoPersonalizado(int id) async {
    if (erroAoExcluir != null) throw erroAoExcluir!;
    exclusoes.add(id);
    _excluido = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  void telaGrande(WidgetTester tester) {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// O botao "Adicionar exercicio" mostra um spinner enquanto a biblioteca
  /// esta aberta; `pumpAndSettle` nunca assenta com ele animando.
  Future<void> avancar(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  group('AdminRepositoryHttp: treinos personalizados', () {
    late List<http.Request> enviadas;

    AdminRepositoryHttp repo(
      String Function(http.Request) corpo, {
      int status = 200,
    }) {
      enviadas = [];
      return AdminRepositoryHttp(
        ApiClient(
          baseUrl: 'http://api.teste',
          client: MockClient((request) async {
            enviadas.add(request);
            return http.Response(corpo(request), status);
          }),
        ),
      );
    }

    test(
      'lista GET /treinos?origem=personalizado com aluno e professor',
      () async {
        final r = repo(
          (_) => jsonEncode({
            'itens': [
              {
                'id_treino': 8,
                'nome': 'Treino da Ana',
                'tipo': 'cardio',
                'id_aluno': 1,
                'id_professor': 10,
                'aluno_nome': 'Ana Lima',
                'professor_nome': 'Prof. Carla',
                'exercicios': <Object>[],
              },
            ],
            'limit': 100,
            'offset': 0,
            'total': 1,
          }),
        );

        final itens = await r.buscarTreinosPersonalizados();

        expect(enviadas.single.url.path, '/treinos');
        expect(enviadas.single.url.queryParameters['origem'], 'personalizado');
        expect(itens.single.id, 8);
        expect(itens.single.vinculados, 'Ana Lima · Prof. Carla');
        expect(itens.single.tipoExibicao, 'Cardio');
      },
    );

    test('detalhe GET /treinos/{id} traz aluno e professor', () async {
      final r = repo(
        (_) => jsonEncode({
          'id_treino': 8,
          'id_admin': null,
          'id_aluno': 1,
          'id_professor': 10,
          'aluno_nome': 'Ana Lima',
          'professor_nome': 'Prof. Carla',
          'nome': 'Treino da Ana',
          'tipo': 'cardio',
          'exercicios': [
            {
              'id_exercicio': 5,
              'nome': 'Supino reto',
              'dificuldade': 'intermediario',
              'ordem': 1,
              'series': 3,
              'repeticoes': 10,
              'carga': '20 kg',
            },
          ],
        }),
      );

      final t = await r.buscarTreino(8);

      expect(enviadas.single.url.path, '/treinos/8');
      expect(t.idAluno, 1);
      expect(t.idProfessor, 10);
      expect(t.alunoNome, 'Ana Lima');
      expect(t.professorNome, 'Prof. Carla');
      expect(t.exercicios.single.nome, 'Supino reto');
    });

    test('alunos e professores: junta as paginas e ordena por nome', () async {
      final r = repo((req) {
        final offset = int.parse(req.url.queryParameters['offset']!);
        final chave = req.url.path == '/aluno' ? 'id_aluno' : 'id_professor';
        final itens = offset == 0
            ? [
                for (var i = 1; i <= 100; i++)
                  {
                    chave: i,
                    'nome': 'Pessoa ${(1000 - i).toString().padLeft(4, '0')}',
                  },
              ]
            : [
                {chave: 101, 'nome': 'Ana'},
              ];
        return jsonEncode({
          'itens': itens,
          'limit': 100,
          'offset': offset,
          'total': 101,
        });
      });

      final alunos = await r.buscarAlunosParaSelecao();
      final professores = await r.buscarProfessoresParaSelecao();

      expect(alunos, hasLength(101));
      expect(alunos.first.nome, 'Ana');
      expect(enviadas.map((e) => e.url.path).toSet(), {'/aluno', '/professor'});
      expect(professores, hasLength(101));
    });

    test('POST /treinos com id_aluno e id_professor', () async {
      final r = repo((_) => '{"id_treino": 1}', status: 201);

      await r.criarTreinoPersonalizado(
        nome: 'Treino da Ana',
        tipo: 'cardio',
        idAluno: 1,
        idProfessor: 10,
        exercicios: const [
          (idExercicio: 5, series: 3, repeticoes: 10, carga: '20 kg', duracaoMinutos: null, duracaoSegundos: null),
        ],
      );

      expect(enviadas.single.method, 'POST');
      expect(enviadas.single.url.path, '/treinos');
      expect(jsonDecode(enviadas.single.body), {
        'nome': 'Treino da Ana',
        'tipo': 'cardio',
        'id_aluno': 1,
        'id_professor': 10,
        'exercicios': [
          {'id_exercicio': 5, 'series': 3, 'repeticoes': 10, 'carga': '20 kg'},
        ],
      });
    });

    test(
      'PATCH /treinos/{id} troca o par; sem tipo, o campo nao vai',
      () async {
        final r = repo((_) => '{}');

        await r.atualizarTreinoPersonalizado(
          8,
          nome: 'Novo nome',
          idAluno: 2,
          idProfessor: 11,
          exercicios: const [],
        );

        expect(enviadas.single.method, 'PATCH');
        expect(enviadas.single.url.path, '/treinos/8');
        final corpo = jsonDecode(enviadas.single.body) as Map<String, dynamic>;
        expect(corpo['id_aluno'], 2);
        expect(corpo['id_professor'], 11);
        expect(corpo, isNot(contains('tipo')));
      },
    );

    test('DELETE /treinos/{id}', () async {
      await repo((_) => '').excluirTreinoPersonalizado(8);

      expect(enviadas.single.method, 'DELETE');
      expect(enviadas.single.url.path, '/treinos/8');
    });
  });

  group('AbasTreinosAdmin', () {
    testWidgets('mostra as tres abas; a atual nao responde ao toque', (
      tester,
    ) async {
      telaGrande(tester);
      final toques = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: AbasTreinosAdmin(
            atual: 2,
            onTreinosLivres: () => toques.add('livres'),
            onExercicios: () => toques.add('exercicios'),
            onPersonalizados: () => toques.add('personalizados'),
          ),
        ),
      );

      for (final r in ['Treinos livres', 'Exercícios', 'Personalizados']) {
        expect(find.text(r), findsOneWidget);
      }
      await tester.tap(find.text('Treinos livres'));
      await tester.tap(find.text('Exercícios'));
      await tester.tap(find.text('Personalizados'));

      expect(toques, ['livres', 'exercicios']);
    });
  });

  group('CampoSelecao', () {
    testWidgets('mostra o hint, o valor e o erro', (tester) async {
      var toques = 0;
      Widget campo({String? valor, String? erro}) => MaterialApp(
        home: Scaffold(
          body: CampoSelecao(
            label: 'Aluno',
            valor: valor,
            hint: 'Selecionar aluno',
            erro: erro,
            onTap: () => toques++,
          ),
        ),
      );

      await tester.pumpWidget(campo(erro: 'Escolha o aluno.'));
      expect(find.text('Aluno'), findsOneWidget);
      expect(find.text('Selecionar aluno'), findsOneWidget);
      expect(find.text('Escolha o aluno.'), findsOneWidget);

      await tester.pumpWidget(campo(valor: 'Ana Lima'));
      expect(find.text('Ana Lima'), findsOneWidget);
      expect(find.text('Selecionar aluno'), findsNothing);
      await tester.tap(find.text('Ana Lima'));
      expect(toques, 1);
    });
  });

  group('TreinosPersonalizadosAdminScreen', () {
    Widget tela({
      EstadoTreinosPersonalizadosAdmin estado =
          EstadoTreinosPersonalizadosAdmin.dados,
      List<TreinoPersonalizadoAdminItem> treinos = const [
        TreinoPersonalizadoAdminItem(
          id: 8,
          nome: 'Treino da Ana',
          tipo: 'cardio',
          alunoNome: 'Ana Lima',
          professorNome: 'Prof. Carla',
        ),
      ],
      VoidCallback? onNovoTreino,
      ValueChanged<TreinoPersonalizadoAdminItem>? onAbrirTreino,
      VoidCallback? onAbrirTreinosLivres,
      ValueChanged<int>? onNavegar,
    }) => MaterialApp(
      home: TreinosPersonalizadosAdminScreen(
        estado: estado,
        treinos: treinos,
        onNovoTreino: onNovoTreino,
        onAbrirTreino: onAbrirTreino,
        onAbrirTreinosLivres: onAbrirTreinosLivres,
        onNavegar: onNavegar,
      ),
    );

    testWidgets('cada treino mostra o nome, o tipo e Aluno · Professor', (
      tester,
    ) async {
      telaGrande(tester);
      await tester.pumpWidget(tela());

      expect(find.text('Treino da Ana'), findsOneWidget);
      expect(find.text('Ana Lima · Prof. Carla'), findsOneWidget);
      // Uma vez no chip do filtro por tipo e outra na etiqueta do treino.
      expect(find.text('Cardio'), findsNWidgets(2));
      // Abas com Personalizados em destaque e as tres presentes.
      expect(find.text('Treinos livres'), findsOneWidget);
      expect(find.text('Exercícios'), findsOneWidget);
      expect(find.text('Personalizados'), findsOneWidget);
    });

    testWidgets('botao Novo treino so aparece com o callback', (tester) async {
      telaGrande(tester);
      await tester.pumpWidget(tela());
      expect(find.text('Novo treino'), findsNothing);

      var toques = 0;
      await tester.pumpWidget(tela(onNovoTreino: () => toques++));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Novo treino'));
      expect(toques, 1);
    });

    testWidgets('tocar num treino chama o callback com ele', (tester) async {
      telaGrande(tester);
      TreinoPersonalizadoAdminItem? aberto;
      await tester.pumpWidget(tela(onAbrirTreino: (t) => aberto = t));

      await tester.tap(find.text('Treino da Ana'));

      expect(aberto?.id, 8);
    });

    testWidgets('estados vazio, erro e sem conexao', (tester) async {
      telaGrande(tester);
      await tester.pumpWidget(
        tela(estado: EstadoTreinosPersonalizadosAdmin.vazio, treinos: const []),
      );
      expect(
        find.text('Nenhum treino personalizado no momento.'),
        findsOneWidget,
      );

      await tester.pumpWidget(
        tela(estado: EstadoTreinosPersonalizadosAdmin.erro),
      );
      expect(
        find.text('Não foi possível carregar os treinos personalizados.'),
        findsOneWidget,
      );

      await tester.pumpWidget(
        tela(estado: EstadoTreinosPersonalizadosAdmin.semConexao),
      );
      expect(
        find.text('Sem conexão. Confira sua internet e tente novamente.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'o rodape e o da casca: outra aba avisa, Treinos volta a lista',
      (tester) async {
        telaGrande(tester);
        final destinos = <int>[];
        var voltou = 0;
        await tester.pumpWidget(
          tela(onNavegar: destinos.add, onAbrirTreinosLivres: () => voltou++),
        );

        Finder noRodape(String rotulo) => find.descendant(
          of: find.byType(BarraNavegacaoAdmin),
          matching: find.text(rotulo),
        );
        await tester.tap(noRodape('Pessoas'));
        expect(destinos, [1]);

        await tester.tap(noRodape('Treinos'));
        expect(destinos, [1]);
        expect(voltou, 1);
      },
    );
  });

  group('SelecaoPessoaAdminScreen', () {
    testWidgets('busca filtra, marca o escolhido e devolve o toque', (
      tester,
    ) async {
      telaGrande(tester);
      PessoaAdminItem? escolhido;
      await tester.pumpWidget(
        MaterialApp(
          home: SelecaoPessoaAdminScreen(
            titulo: 'Selecionar aluno',
            hintBusca: 'Buscar aluno',
            estado: EstadoSelecaoPessoaAdmin.dados,
            pessoas: const [_ana, _bruno],
            selecionadoId: _ana.id,
            onSelecionar: (p) => escolhido = p,
          ),
        ),
      );

      expect(find.text('Ana Lima'), findsOneWidget);
      expect(find.text('Bruno Costa'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'brun');
      await tester.pump();
      expect(find.text('Ana Lima'), findsNothing);

      await tester.tap(find.text('Bruno Costa'));
      expect(escolhido?.id, 2);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump();
      expect(find.text('Nenhum resultado para a busca.'), findsOneWidget);
    });
  });

  group('MontarTreinoLivreAdminScreen como personalizado', () {
    testWidgets('sem aluno e professor nao salva e mostra os dois avisos', (
      tester,
    ) async {
      var salvou = 0;
      telaGrande(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: MontarTreinoLivreAdminScreen(
            personalizado: true,
            onSalvarTreino: (_) async => salvou++,
          ),
        ),
      );
      await tester.enterText(find.byType(TextFormField).first, 'Treino');

      await tester.tap(find.text('Salvar treino livre'));
      await tester.pumpAndSettle();

      expect(salvou, 0);
      expect(find.text('Escolha o aluno.'), findsOneWidget);
      expect(find.text('Escolha o professor.'), findsOneWidget);
    });

    testWidgets('escolhidos aluno e professor, o rascunho leva os dois ids', (
      tester,
    ) async {
      TreinoLivreAdminDraft? salvo;
      telaGrande(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: MontarTreinoLivreAdminScreen(
            titulo: 'Montar treino personalizado',
            textoBotao: 'Salvar treino',
            personalizado: true,
            onEscolherAluno: (_) async => _bruno,
            onEscolherProfessor: (_) async => _diego,
            onSalvarTreino: (d) async => salvo = d,
          ),
        ),
      );
      await tester.enterText(
        find.byType(TextFormField).first,
        'Treino do Bruno',
      );
      await tester.tap(find.text('Selecionar aluno'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Selecionar professor'));
      await tester.pumpAndSettle();
      expect(find.text('Bruno Costa'), findsOneWidget);
      expect(find.text('Prof. Diego'), findsOneWidget);

      await tester.tap(find.text('Salvar treino'));
      await tester.pumpAndSettle();

      expect(salvo?.idAluno, 2);
      expect(salvo?.idProfessor, 11);
      expect(salvo?.nome, 'Treino do Bruno');
    });

    testWidgets('o treino livre nao mostra aluno nem professor', (
      tester,
    ) async {
      telaGrande(tester);
      await tester.pumpWidget(
        const MaterialApp(home: MontarTreinoLivreAdminScreen()),
      );

      expect(find.text('Aluno'), findsNothing);
      expect(find.text('Professor'), findsNothing);
      expect(find.text('Disponível para todos os alunos'), findsOneWidget);
    });
  });

  group('fluxos pelas abas', () {
    Future<List<int>> abrirTreinosLivres(
      WidgetTester tester,
      _AdminFalso admin,
    ) async {
      Repositorios.admin = admin;
      telaGrande(tester);
      final destinos = <int>[];
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: PaginaTreinosLivresAdmin(onNavegar: destinos.add),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return destinos;
    }

    testWidgets(
      'Treinos livres -> Personalizados -> Exercicios -> Treinos livres',
      (tester) async {
        await abrirTreinosLivres(tester, _AdminFalso());

        await tester.tap(find.text('Personalizados'));
        await tester.pumpAndSettle();
        expect(find.byType(TreinosPersonalizadosAdminScreen), findsOneWidget);
        expect(find.text('Treino da Ana'), findsOneWidget);
        expect(find.text('Ana Lima · Prof. Carla'), findsOneWidget);

        await tester.tap(find.text('Exercícios'));
        await tester.pumpAndSettle();
        expect(find.byType(BibliotecaExerciciosAdminScreen), findsOneWidget);
        expect(find.byType(TreinosPersonalizadosAdminScreen), findsNothing);

        // De volta pelas abas: Personalizados e, por fim, Treinos livres.
        await tester.tap(find.text('Personalizados'));
        await tester.pumpAndSettle();
        expect(find.byType(TreinosPersonalizadosAdminScreen), findsOneWidget);

        await tester.tap(find.text('Treinos livres'));
        await tester.pumpAndSettle();
        expect(find.byType(TreinosPersonalizadosAdminScreen), findsNothing);
        expect(find.byType(BibliotecaExerciciosAdminScreen), findsNothing);
      },
    );

    testWidgets('do rodape dos personalizados, outra aba leva direto a ela', (
      tester,
    ) async {
      final destinos = await abrirTreinosLivres(tester, _AdminFalso());
      await tester.tap(find.text('Personalizados'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(BarraNavegacaoAdmin),
          matching: find.text('Aulas'),
        ),
      );
      await tester.pumpAndSettle();

      expect(destinos, [2]);
      expect(find.byType(TreinosPersonalizadosAdminScreen), findsNothing);
    });

    testWidgets('detalhe mostra aluno e professor; editar troca o aluno', (
      tester,
    ) async {
      final admin = _AdminFalso();
      await abrirTreinosLivres(tester, admin);
      await tester.tap(find.text('Personalizados'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Treino da Ana'));
      await tester.pumpAndSettle();
      // Detalhe: seções Aluno e Professor com os nomes.
      expect(find.text('Aluno'), findsOneWidget);
      expect(find.text('Ana Lima'), findsOneWidget);
      expect(find.text('Professor'), findsOneWidget);
      expect(find.text('Prof. Carla'), findsOneWidget);

      await tester.tap(find.text('Editar treino'));
      await tester.pumpAndSettle();
      // Formulário preenchido com o par atual.
      expect(find.text('Ana Lima'), findsOneWidget);
      expect(find.text('Prof. Carla'), findsOneWidget);

      await tester.tap(find.text('Ana Lima'));
      await tester.pumpAndSettle();
      expect(find.text('Selecionar aluno'), findsOneWidget);
      await tester.tap(find.text('Bruno Costa'));
      await tester.pumpAndSettle();
      expect(find.text('Bruno Costa'), findsOneWidget);

      await tester.tap(find.text('Prof. Carla'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prof. Diego'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();

      expect(admin.atualizacoes, hasLength(1));
      final a = admin.atualizacoes.single;
      expect(a.id, 8);
      expect(a.idAluno, 2);
      expect(a.idProfessor, 11);
      expect(a.exercicios.map((e) => e.idExercicio), [5]);
      // Voltou ao detalhe, ja com o novo par.
      expect(find.text('Treino atualizado.'), findsOneWidget);
      expect(find.text('Bruno Costa'), findsOneWidget);
      expect(find.text('Prof. Diego'), findsOneWidget);
    });

    testWidgets('Novo treino: escolhe aluno, professor e exercicio e salva', (
      tester,
    ) async {
      final admin = _AdminFalso();
      await abrirTreinosLivres(tester, admin);
      await tester.tap(find.text('Personalizados'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Novo treino'));
      await tester.pumpAndSettle();
      expect(find.text('Montar treino personalizado'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).first,
        'Treino do Bruno',
      );
      await tester.tap(find.text('Selecionar aluno'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bruno Costa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Selecionar professor'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prof. Diego'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Adicionar exercício'));
      await avancar(tester);
      await tester.tap(find.text('Remada curvada'));
      await avancar(tester);
      final campos = find.byType(TextFormField);
      await tester.enterText(campos.at(0), '4');
      await tester.enterText(campos.at(1), '12');
      await tester.enterText(campos.at(2), '25 kg');
      await tester.tap(find.text('Adicionar ao treino'));
      await avancar(tester);

      await tester.tap(find.text('Salvar treino'));
      await avancar(tester);

      expect(admin.criados, hasLength(1));
      final c = admin.criados.single;
      expect(c.nome, 'Treino do Bruno');
      expect(c.idAluno, 2);
      expect(c.idProfessor, 11);
      expect(c.exercicios.single.idExercicio, 20);
      // De volta a lista, que ja mostra o novo treino.
      expect(find.text('Treino do Bruno'), findsOneWidget);
      expect(find.text('Bruno Costa · Prof. Diego'), findsOneWidget);
    });

    testWidgets('excluir pede confirmacao e remove o treino da lista', (
      tester,
    ) async {
      final admin = _AdminFalso();
      await abrirTreinosLivres(tester, admin);
      await tester.tap(find.text('Personalizados'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Treino da Ana'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar treino'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      expect(find.text('Excluir o treino?'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Excluir'),
        ),
      );
      await tester.pumpAndSettle();

      expect(admin.exclusoes, [8]);
      // Voltou para a lista (edicao e detalhe fecharam), sem o treino.
      expect(find.byType(TreinosPersonalizadosAdminScreen), findsOneWidget);
      expect(find.text('Treino da Ana'), findsNothing);
      expect(find.text('Treino excluído.'), findsOneWidget);
    });

    testWidgets('treino com execucoes: avisa e continua na edicao', (
      tester,
    ) async {
      final admin = _AdminFalso(
        erroAoExcluir: const ApiException(
          statusCode: 409,
          codigo: 'REGISTRO_EM_USO',
        ),
      );
      await abrirTreinosLivres(tester, admin);
      await tester.tap(find.text('Personalizados'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Treino da Ana'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar treino'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Excluir'),
        ),
      );
      await tester.pumpAndSettle();

      expect(admin.exclusoes, isEmpty);
      expect(
        find.text(
          'Este treino tem execuções registradas e não pode ser excluído.',
        ),
        findsOneWidget,
      );
      expect(find.text('Salvar alterações'), findsOneWidget);
    });
  });

  testWidgets(
    'PaginaMontarTreinoPersonalizadoAdmin existe como entrada de criacao',
    (tester) async {
      Repositorios.admin = _AdminFalso();
      telaGrande(tester);
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: PaginaMontarTreinoPersonalizadoAdmin()),
        ),
      );

      expect(find.text('Montar treino personalizado'), findsOneWidget);
      expect(
        find.text('Exclusivo do aluno e do professor escolhidos'),
        findsOneWidget,
      );
    },
  );
}
