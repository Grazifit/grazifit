import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/exercicios/screens/exercicio_detalhe_admin_screen.dart';
import 'package:grazifit_app/features/exercicios/screens/novo_exercicio_admin_screen.dart';
import 'package:grazifit_app/features/exercicios/state/exercicio_detalhe_admin_state.dart';
import 'package:grazifit_app/features/exercicios/state/novo_exercicio_admin_form_state.dart';
import 'package:grazifit_app/features/inicio/data/admin_repository.dart';
import 'package:grazifit_app/features/inicio/screens/paginas_admin.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _AdminFalso implements AdminRepository {
  _AdminFalso({this.erroAoExcluir});

  final ApiException? erroAoExcluir;

  var atual = const ExercicioDetalheAdminItem(
    id: 5,
    nome: 'Supino reto',
    instrucoes: 'Empurre a barra.',
    descricao: 'Peitoral',
    dificuldade: 'intermediario',
  );
  final atualizacoes = <NovoExercicioAdminInput>[];
  final exclusoes = <int>[];

  @override
  Future<ExercicioDetalheAdminItem> buscarExercicio(int id) async => atual;

  @override
  Future<void> atualizarExercicio(int id, NovoExercicioAdminInput dados) async {
    atualizacoes.add(dados);
    atual = ExercicioDetalheAdminItem(
      id: id,
      nome: dados.nome,
      instrucoes: dados.instrucoes,
      descricao: dados.descricao,
      dificuldade: dados.dificuldade,
    );
  }

  @override
  Future<void> excluirExercicio(int id) async {
    if (erroAoExcluir != null) throw erroAoExcluir!;
    exclusoes.add(id);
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

  group('AdminRepositoryHttp: atualizar e excluir exercicio', () {
    late List<http.Request> enviadas;

    AdminRepositoryHttp repo({int status = 200, String corpo = '{}'}) {
      enviadas = [];
      return AdminRepositoryHttp(
        ApiClient(
          baseUrl: 'http://api.teste',
          client: MockClient((request) async {
            enviadas.add(request);
            return http.Response(corpo, status);
          }),
        ),
      );
    }

    test('PATCH /exercicio/{id} com os campos preenchidos', () async {
      await repo().atualizarExercicio(
        5,
        const NovoExercicioAdminInput(
          nome: 'Supino inclinado',
          instrucoes: 'Incline o banco.',
          descricao: ' Peitoral superior ',
          dificuldade: 'avancado',
        ),
      );

      expect(enviadas.single.method, 'PATCH');
      expect(enviadas.single.url.path, '/exercicio/5');
      expect(jsonDecode(enviadas.single.body), {
        'nome': 'Supino inclinado',
        'instrucoes': 'Incline o banco.',
        'dificuldade': 'avancado',
        'descricao': 'Peitoral superior',
      });
    });

    test(
      'descricao em branco nao e enviada (o backend nao aceita vazio)',
      () async {
        await repo().atualizarExercicio(
          5,
          const NovoExercicioAdminInput(
            nome: 'Supino',
            instrucoes: 'x',
            descricao: '   ',
            dificuldade: 'iniciante',
          ),
        );
        await repo().atualizarExercicio(
          5,
          const NovoExercicioAdminInput(
            nome: 'Supino',
            instrucoes: 'x',
            dificuldade: 'iniciante',
          ),
        );

        expect(
          jsonDecode(enviadas.single.body) as Map<String, dynamic>,
          isNot(contains('descricao')),
        );
      },
    );

    test('DELETE /exercicio/{id}', () async {
      await repo(status: 204, corpo: '').excluirExercicio(5);

      expect(enviadas.single.method, 'DELETE');
      expect(enviadas.single.url.path, '/exercicio/5');
    });

    test('exercicio em uso (409) sobe como ApiException', () async {
      final r = repo(
        status: 409,
        corpo: jsonEncode({'codigo': 'REGISTRO_EM_USO', 'mensagem': 'x'}),
      );

      await expectLater(
        r.excluirExercicio(5),
        throwsA(
          isA<ApiException>()
              .having((e) => e.status, 'status', 409)
              .having((e) => e.codigo, 'codigo', 'REGISTRO_EM_USO'),
        ),
      );
    });
  });

  group('NovoExercicioAdminScreen', () {
    testWidgets('sem parametros de edicao continua sendo o cadastro', (
      tester,
    ) async {
      telaGrande(tester);
      await tester.pumpWidget(
        const MaterialApp(home: NovoExercicioAdminScreen()),
      );

      expect(find.text('Novo exercício'), findsOneWidget);
      expect(find.text('Salvar exercício'), findsOneWidget);
      expect(find.text('Excluir exercício'), findsNothing);
    });

    testWidgets('modo edicao: preenchido, com a linha Excluir', (tester) async {
      telaGrande(tester);
      var excluiu = 0;
      NovoExercicioAdminInput? salvo;
      await tester.pumpWidget(
        MaterialApp(
          home: NovoExercicioAdminScreen(
            titulo: 'Editar exercício',
            textoBotao: 'Salvar alterações',
            exercicioInicial: const NovoExercicioAdminInput(
              nome: 'Supino reto',
              instrucoes: 'Empurre a barra.',
              descricao: 'Peitoral',
              dificuldade: 'avancado',
            ),
            onSalvar: (d) => salvo = d,
            onExcluir: () => excluiu++,
          ),
        ),
      );

      expect(find.text('Editar exercício'), findsOneWidget);
      expect(find.text('Supino reto'), findsOneWidget);
      expect(find.text('Empurre a barra.'), findsOneWidget);
      expect(find.text('Peitoral'), findsOneWidget);
      expect(find.text('Excluir exercício'), findsOneWidget);

      await tester.tap(find.text('Excluir'));
      expect(excluiu, 1);

      // A dificuldade inicial vem do exercicio, nao do padrao do cadastro.
      await tester.tap(find.text('Salvar alterações'));
      expect(salvo?.dificuldade, 'avancado');
      expect(salvo?.nome, 'Supino reto');
    });

    testWidgets('enquanto exclui, salvar e excluir ficam desativados', (
      tester,
    ) async {
      telaGrande(tester);
      var toques = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: NovoExercicioAdminScreen(
            exercicioInicial: const NovoExercicioAdminInput(
              nome: 'Supino',
              instrucoes: 'x',
              dificuldade: 'iniciante',
            ),
            excluindo: true,
            onSalvar: (_) => toques++,
            onExcluir: () => toques++,
          ),
        ),
      );

      await tester.tap(find.text('Salvar exercício'), warnIfMissed: false);
      expect(toques, 0);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });

  group('ExercicioDetalheAdminScreen', () {
    const item = ExercicioDetalheAdminItem(
      id: 5,
      nome: 'Supino reto',
      instrucoes: 'Empurre a barra.',
      dificuldade: 'intermediario',
    );

    testWidgets('botao Editar so aparece com onEditar e com dados', (
      tester,
    ) async {
      telaGrande(tester);
      Widget tela({
        VoidCallback? onEditar,
        EstadoExercicioDetalheAdmin estado = EstadoExercicioDetalheAdmin.dados,
      }) => MaterialApp(
        home: ExercicioDetalheAdminScreen(
          estado: estado,
          exercicio: item,
          onEditar: onEditar,
        ),
      );

      await tester.pumpWidget(tela());
      expect(find.text('Editar exercício'), findsNothing);

      var toques = 0;
      await tester.pumpWidget(tela(onEditar: () => toques++));
      expect(find.text('Editar exercício'), findsOneWidget);
      await tester.tap(find.text('Editar exercício'));
      expect(toques, 1);

      await tester.pumpWidget(
        tela(onEditar: () {}, estado: EstadoExercicioDetalheAdmin.erro),
      );
      expect(find.text('Editar exercício'), findsNothing);
    });
  });

  group('editar e excluir pelo detalhe', () {
    Future<void> abrir(WidgetTester tester, _AdminFalso admin) async {
      Repositorios.admin = admin;
      telaGrande(tester);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const PaginaExercicioDetalheAdmin(id: 5),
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
      await tester.tap(find.text('Editar exercício'));
      await tester.pumpAndSettle();
    }

    Finder naConfirmacao(String texto) => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(texto),
    );

    testWidgets('edita, salva e o detalhe mostra o valor novo', (tester) async {
      final admin = _AdminFalso();
      await abrir(tester, admin);

      // Formulario preenchido com o exercicio.
      expect(find.text('Editar exercício'), findsOneWidget);
      expect(find.text('Supino reto'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).first,
        'Supino inclinado',
      );
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();

      expect(admin.atualizacoes, hasLength(1));
      expect(admin.atualizacoes.single.nome, 'Supino inclinado');
      expect(admin.atualizacoes.single.dificuldade, 'intermediario');
      // Voltou ao detalhe, ja com o nome novo, e avisou.
      expect(find.text('Supino inclinado'), findsOneWidget);
      expect(find.text('Exercício atualizado.'), findsOneWidget);
    });

    testWidgets('nome vazio nao salva', (tester) async {
      final admin = _AdminFalso();
      await abrir(tester, admin);

      await tester.enterText(find.byType(TextFormField).first, '   ');
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();

      expect(admin.atualizacoes, isEmpty);
      expect(find.text('Campo obrigatório'), findsOneWidget);
    });

    testWidgets('voltar na confirmacao nao exclui', (tester) async {
      final admin = _AdminFalso();
      await abrir(tester, admin);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      expect(find.text('Excluir o exercício?'), findsOneWidget);

      await tester.tap(naConfirmacao('Voltar'));
      await tester.pumpAndSettle();

      expect(admin.exclusoes, isEmpty);
      expect(find.text('Editar exercício'), findsOneWidget);
    });

    testWidgets('confirmar exclui e volta para a tela de origem', (
      tester,
    ) async {
      final admin = _AdminFalso();
      await abrir(tester, admin);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      await tester.tap(naConfirmacao('Excluir'));
      await tester.pumpAndSettle();

      expect(admin.exclusoes, [5]);
      // Fechou a edicao e o detalhe: voltou ao ponto de partida.
      expect(find.text('abrir'), findsOneWidget);
      expect(find.text('Exercício excluído.'), findsOneWidget);
    });

    testWidgets('exercicio em uso num treino: mostra o aviso e fica na edicao', (
      tester,
    ) async {
      final admin = _AdminFalso(
        erroAoExcluir: const ApiException(
          statusCode: 409,
          codigo: 'REGISTRO_EM_USO',
        ),
      );
      await abrir(tester, admin);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      await tester.tap(naConfirmacao('Excluir'));
      await tester.pumpAndSettle();

      expect(admin.exclusoes, isEmpty);
      expect(
        find.text(
          'Este exercício está em uso em algum treino e não pode ser excluído.',
        ),
        findsOneWidget,
      );
      expect(find.text('Salvar alterações'), findsOneWidget);
    });
  });
}
