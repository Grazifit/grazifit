import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/exercicios/state/biblioteca_exercicios_admin_state.dart';
import 'package:grazifit_app/features/inicio/data/admin_repository.dart';
import 'package:grazifit_app/features/inicio/screens/paginas_admin.dart';
import 'package:grazifit_app/features/treinos/screens/montar_treino_livre_admin_screen.dart';
import 'package:grazifit_app/features/treinos/state/treino_livre_detalhe_admin_state.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _supino = ExercicioDoTreinoAdminItem(
  idExercicio: 5,
  nome: 'Supino reto',
  dificuldade: 'intermediario',
  ordem: 1,
  series: 3,
  repeticoes: 10,
  carga: '20 kg',
);
const _agachamento = ExercicioDoTreinoAdminItem(
  idExercicio: 9,
  nome: 'Agachamento',
  dificuldade: 'iniciante',
  ordem: 2,
  series: 4,
  repeticoes: 8,
  carga: 'peso do corpo',
);

class _AtualizacaoTreino {
  _AtualizacaoTreino(this.id, this.nome, this.tipo, this.exercicios);

  final int id;
  final String nome;
  final String? tipo;
  final List<ExercicioDoTreinoLivre> exercicios;
}

class _AdminFalso implements AdminRepository {
  _AdminFalso({this.tipo = 'resistencia', this.erroAoExcluir});

  final ApiException? erroAoExcluir;
  String tipo;
  var _nome = 'Full body';
  var _exercicios = const [_supino, _agachamento];

  final atualizacoes = <_AtualizacaoTreino>[];
  final exclusoes = <int>[];

  @override
  Future<TreinoLivreDetalheAdminData> buscarTreinoLivre(int id) async =>
      TreinoLivreDetalheAdminData(
        id: id,
        nome: _nome,
        tipo: tipo,
        exercicios: _exercicios,
      );

  @override
  Future<List<ExercicioBibliotecaAdminItem>> buscarExercicios() async => const [
    ExercicioBibliotecaAdminItem(
      id: 20,
      nome: 'Remada curvada',
      dificuldade: 'avancado',
    ),
  ];

  @override
  Future<void> atualizarTreinoLivre(
    int id, {
    required String nome,
    String? tipo,
    required List<ExercicioDoTreinoLivre> exercicios,
  }) async {
    atualizacoes.add(_AtualizacaoTreino(id, nome, tipo, exercicios));
    _nome = nome;
    if (tipo != null) this.tipo = tipo;
    _exercicios = [
      for (var i = 0; i < exercicios.length; i++)
        ExercicioDoTreinoAdminItem(
          idExercicio: exercicios[i].idExercicio,
          nome: 'Exercicio ${exercicios[i].idExercicio}',
          dificuldade: 'iniciante',
          ordem: i + 1,
          series: exercicios[i].series,
          repeticoes: exercicios[i].repeticoes,
          carga: exercicios[i].carga,
        ),
    ];
  }

  @override
  Future<void> excluirTreinoLivre(int id) async {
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

  /// O botao "Adicionar exercicio" mostra um spinner enquanto a biblioteca
  /// esta aberta; `pumpAndSettle` nunca assenta com ele animando.
  Future<void> avancar(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  group('AdminRepositoryHttp: atualizar e excluir treino livre', () {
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

    test('PATCH /treinos/{id} manda nome, tipo e a lista na ordem', () async {
      await repo().atualizarTreinoLivre(
        8,
        nome: 'Full body 2',
        tipo: 'cardio',
        exercicios: const [
          (idExercicio: 9, series: 4, repeticoes: 8, carga: 'peso do corpo', duracaoMinutos: null, duracaoSegundos: null),
          (idExercicio: 5, series: 3, repeticoes: 10, carga: '20 kg', duracaoMinutos: null, duracaoSegundos: null),
        ],
      );

      expect(enviadas.single.method, 'PATCH');
      expect(enviadas.single.url.path, '/treinos/8');
      expect(jsonDecode(enviadas.single.body), {
        'nome': 'Full body 2',
        'tipo': 'cardio',
        'exercicios': [
          {
            'id_exercicio': 9,
            'series': 4,
            'repeticoes': 8,
            'carga': 'peso do corpo',
          },
          {'id_exercicio': 5, 'series': 3, 'repeticoes': 10, 'carga': '20 kg'},
        ],
      });
    });

    test('sem tipo, o campo nao e enviado', () async {
      await repo().atualizarTreinoLivre(
        8,
        nome: 'Full body',
        exercicios: const [],
      );

      final corpo = jsonDecode(enviadas.single.body) as Map<String, dynamic>;
      expect(corpo, isNot(contains('tipo')));
      expect(corpo['exercicios'], isEmpty);
    });

    test('DELETE /treinos/{id}', () async {
      await repo(status: 204, corpo: '').excluirTreinoLivre(8);

      expect(enviadas.single.method, 'DELETE');
      expect(enviadas.single.url.path, '/treinos/8');
    });

    test('treino com execucoes (409) sobe como ApiException', () async {
      final r = repo(
        status: 409,
        corpo: jsonEncode({'codigo': 'REGISTRO_EM_USO', 'mensagem': 'x'}),
      );

      await expectLater(
        r.excluirTreinoLivre(8),
        throwsA(
          isA<ApiException>()
              .having((e) => e.status, 'status', 409)
              .having((e) => e.codigo, 'codigo', 'REGISTRO_EM_USO'),
        ),
      );
    });
  });

  group('MontarTreinoLivreAdminScreen em modo edicao', () {
    const supino = ExercicioTreinoLivreAdmin(
      id: '5',
      nome: 'Supino reto',
      series: 3,
      repeticoes: 10,
      carga: '20 kg',
    );
    const agachamento = ExercicioTreinoLivreAdmin(
      id: '9',
      nome: 'Agachamento',
      series: 4,
      repeticoes: 8,
      carga: 'peso do corpo',
    );

    Widget tela({
      bool edicao = true,
      List<ExercicioTreinoLivreAdmin> exercicios = const [supino, agachamento],
      Future<void> Function(TreinoLivreAdminDraft)? onSalvar,
      VoidCallback? onExcluir,
      bool excluindo = false,
      Future<ExercicioTreinoLivreAdmin?> Function(ExercicioTreinoLivreAdmin)?
      onEditar,
      TipoTreinoLivreAdmin? tipoInicial = TipoTreinoLivreAdmin.cardio,
    }) => MaterialApp(
      home: MontarTreinoLivreAdminScreen(
        titulo: edicao ? 'Editar treino' : 'Montar treino livre',
        textoBotao: edicao ? 'Salvar alterações' : 'Salvar treino livre',
        nomeInicial: edicao ? 'Full body' : null,
        tipoInicial: tipoInicial,
        edicao: edicao,
        exerciciosIniciais: exercicios,
        onSalvarTreino: onSalvar,
        onExcluirTreino: onExcluir,
        excluindo: excluindo,
        onEditarExercicio: onEditar,
      ),
    );

    testWidgets('preenche nome e exercicios, com lixeira e linha Excluir', (
      tester,
    ) async {
      telaGrande(tester);
      await tester.pumpWidget(tela(onExcluir: () {}, onSalvar: (_) async {}));

      expect(find.text('Editar treino'), findsOneWidget);
      expect(find.text('Full body'), findsOneWidget);
      expect(find.text('Supino reto'), findsOneWidget);
      expect(find.text('3 × 10 · 20 kg'), findsOneWidget);
      expect(find.text('Agachamento'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsNWidgets(2));
      expect(find.text('Excluir treino'), findsOneWidget);
      expect(find.text('Salvar alterações'), findsOneWidget);
    });

    testWidgets('na criacao nao aparece lixeira nem Excluir treino', (
      tester,
    ) async {
      telaGrande(tester);
      await tester.pumpWidget(tela(edicao: false));

      expect(find.byIcon(Icons.delete_outline), findsNothing);
      expect(find.text('Excluir treino'), findsNothing);
      expect(find.text('Salvar treino livre'), findsOneWidget);
    });

    testWidgets('remover tira o exercicio da lista e so vale ao salvar', (
      tester,
    ) async {
      telaGrande(tester);
      TreinoLivreAdminDraft? salvo;
      await tester.pumpWidget(tela(onSalvar: (d) async => salvo = d));

      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();

      expect(find.text('Supino reto'), findsNothing);
      expect(find.text('Agachamento'), findsOneWidget);
      expect(salvo, isNull);

      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();
      expect(salvo!.exercicios.map((e) => e.id), ['9']);
      expect(salvo!.nome, 'Full body');
    });

    testWidgets('tocar na linha edita series, repeticoes e carga', (
      tester,
    ) async {
      telaGrande(tester);
      TreinoLivreAdminDraft? salvo;
      ExercicioTreinoLivreAdmin? recebido;
      await tester.pumpWidget(
        tela(
          onSalvar: (d) async => salvo = d,
          onEditar: (e) async {
            recebido = e;
            return const ExercicioTreinoLivreAdmin(
              id: '5',
              nome: 'Supino reto',
              series: 5,
              repeticoes: 6,
              carga: '30 kg',
            );
          },
        ),
      );

      await tester.tap(find.text('Supino reto'));
      await tester.pumpAndSettle();

      expect(recebido?.series, 3);
      expect(find.text('5 × 6 · 30 kg'), findsOneWidget);
      expect(find.text('3 × 10 · 20 kg'), findsNothing);

      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();
      expect(salvo!.exercicios.first.resumo, '5 × 6 · 30 kg');
      // A ordem se mantem: o editado continua em primeiro.
      expect(salvo!.exercicios.map((e) => e.id), ['5', '9']);
    });

    testWidgets('cancelar a edicao do exercicio nao muda nada', (tester) async {
      telaGrande(tester);
      await tester.pumpWidget(tela(onEditar: (_) async => null));

      await tester.tap(find.text('Supino reto'));
      await tester.pumpAndSettle();

      expect(find.text('3 × 10 · 20 kg'), findsOneWidget);
    });

    testWidgets('o mesmo exercicio duas vezes nao quebra a lista', (
      tester,
    ) async {
      telaGrande(tester);
      TreinoLivreAdminDraft? salvo;
      await tester.pumpWidget(
        tela(
          exercicios: const [supino, agachamento, supino],
          onSalvar: (d) async => salvo = d,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Supino reto'), findsNWidgets(2));

      await tester.tap(find.byIcon(Icons.delete_outline).last);
      await tester.pumpAndSettle();
      expect(find.text('Supino reto'), findsOneWidget);

      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();
      expect(salvo!.exercicios.map((e) => e.id), ['5', '9']);
    });

    testWidgets('Excluir treino chama o callback ao tocar', (tester) async {
      telaGrande(tester);
      var chamadas = 0;
      await tester.pumpWidget(tela(onExcluir: () => chamadas++));

      await tester.tap(find.text('Excluir'));

      expect(chamadas, 1);
    });

    testWidgets('excluindo: mostra o indicador e desativa salvar e excluir', (
      tester,
    ) async {
      telaGrande(tester);
      var toques = 0;
      await tester.pumpWidget(
        tela(
          excluindo: true,
          onExcluir: () => toques++,
          onSalvar: (_) async => toques++,
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.text('Salvar alterações'), warnIfMissed: false);
      await tester.tap(find.byType(TextButton).last, warnIfMissed: false);
      await tester.pump();
      expect(toques, 0);
    });

    testWidgets('oferece Força e Hipertrofia e envia o escolhido', (
      tester,
    ) async {
      telaGrande(tester);
      final salvos = <TreinoLivreAdminDraft>[];
      await tester.pumpWidget(
        tela(tipoInicial: null, onSalvar: (d) async => salvos.add(d)),
      );
      expect(find.text('Força'), findsOneWidget);
      expect(find.text('Hipertrofia'), findsOneWidget);

      await tester.tap(find.text('Hipertrofia'));
      await tester.pump();
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();
      expect(salvos.last.tipo, TipoTreinoLivreAdmin.hipertrofia);
      expect(salvos.last.tipoAlterado, isTrue);

      await tester.tap(find.text('Força'));
      await tester.pump();
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();
      expect(salvos.last.tipo, TipoTreinoLivreAdmin.forca);
    });

    testWidgets('tipo fora das opcoes: so e enviado se o Admin escolher', (
      tester,
    ) async {
      telaGrande(tester);
      final salvos = <TreinoLivreAdminDraft>[];
      await tester.pumpWidget(
        tela(tipoInicial: null, onSalvar: (d) async => salvos.add(d)),
      );

      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();
      expect(salvos.last.tipoAlterado, isFalse);

      await tester.tap(find.text('Cardio'));
      await tester.pump();
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();
      expect(salvos.last.tipoAlterado, isTrue);
      expect(salvos.last.tipo, TipoTreinoLivreAdmin.cardio);
    });
  });

  group('editar e excluir pelo detalhe do treino', () {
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
                      builder: (_) =>
                          const PaginaTreinoLivreDetalheAdmin(id: 8),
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

    Future<void> editar(WidgetTester tester) async {
      await tester.tap(find.text('Editar treino'));
      await tester.pumpAndSettle();
    }

    Finder naConfirmacao(String texto) => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(texto),
    );

    testWidgets('o detalhe mostra o botao Editar treino', (tester) async {
      await abrir(tester, _AdminFalso());

      expect(find.text('Full body'), findsOneWidget);
      expect(find.text('Editar treino'), findsOneWidget);
    });

    testWidgets('remove um exercicio, salva e o detalhe mostra o resultado', (
      tester,
    ) async {
      final admin = _AdminFalso();
      await abrir(tester, admin);
      await editar(tester);

      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();

      expect(admin.atualizacoes, hasLength(1));
      final a = admin.atualizacoes.single;
      expect(a.id, 8);
      expect(a.nome, 'Full body');
      expect(a.tipo, 'resistencia');
      expect(a.exercicios.map((e) => e.idExercicio), [9]);
      // Voltou ao detalhe, ja com a lista nova, e avisou.
      expect(find.text('Treino atualizado.'), findsOneWidget);
      expect(find.text('Editar treino'), findsOneWidget);
      expect(find.text('Exercicio 9'), findsOneWidget);
      expect(find.text('Exercicio 5'), findsNothing);
    });

    testWidgets('edita as series de um exercicio e salva', (tester) async {
      final admin = _AdminFalso();
      await abrir(tester, admin);
      await editar(tester);

      await tester.tap(find.text('Supino reto'));
      await tester.pumpAndSettle();
      // Tela de dados do exercicio, preenchida.
      expect(find.text('Editar exercício'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text('20 kg'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(0), '5');
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();
      expect(find.text('5 × 10 · 20 kg'), findsOneWidget);

      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();
      final a = admin.atualizacoes.single;
      expect(a.exercicios.first.series, 5);
      expect(a.exercicios.first.repeticoes, 10);
      expect(a.exercicios.map((e) => e.idExercicio), [5, 9]);
    });

    testWidgets('adiciona um exercicio da biblioteca ao treino', (
      tester,
    ) async {
      final admin = _AdminFalso();
      await abrir(tester, admin);
      await editar(tester);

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

      expect(find.text('Remada curvada'), findsOneWidget);
      await tester.tap(find.text('Salvar alterações'));
      await avancar(tester);

      expect(admin.atualizacoes.single.exercicios.map((e) => e.idExercicio), [
        5,
        9,
        20,
      ]);
    });

    testWidgets('nome vazio nao salva', (tester) async {
      final admin = _AdminFalso();
      await abrir(tester, admin);
      await editar(tester);

      await tester.enterText(find.byType(TextFormField).first, '  ');
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();

      expect(admin.atualizacoes, isEmpty);
      expect(find.text('Informe o nome do treino.'), findsOneWidget);
    });

    testWidgets('voltar na confirmacao nao exclui', (tester) async {
      final admin = _AdminFalso();
      await abrir(tester, admin);
      await editar(tester);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      expect(find.text('Excluir o treino?'), findsOneWidget);
      await tester.tap(naConfirmacao('Voltar'));
      await tester.pumpAndSettle();

      expect(admin.exclusoes, isEmpty);
      expect(find.text('Salvar alterações'), findsOneWidget);
    });

    testWidgets('confirmar exclui o treino e volta para a tela de origem', (
      tester,
    ) async {
      final admin = _AdminFalso();
      await abrir(tester, admin);
      await editar(tester);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      await tester.tap(naConfirmacao('Excluir'));
      await tester.pumpAndSettle();

      expect(admin.exclusoes, [8]);
      expect(find.text('abrir'), findsOneWidget);
      expect(find.text('Treino excluído.'), findsOneWidget);
    });

    testWidgets('treino com execucoes: avisa e fica na edicao', (tester) async {
      final admin = _AdminFalso(
        erroAoExcluir: const ApiException(
          statusCode: 409,
          codigo: 'REGISTRO_EM_USO',
        ),
      );
      await abrir(tester, admin);
      await editar(tester);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      await tester.tap(naConfirmacao('Excluir'));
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

    testWidgets('tipo forca e uma opcao valida e segue ao salvar', (
      tester,
    ) async {
      final admin = _AdminFalso(tipo: 'forca');
      await abrir(tester, admin);
      await editar(tester);

      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();

      expect(admin.atualizacoes.single.tipo, 'forca');
    });

    testWidgets('tipo desconhecido nao e sobrescrito ao salvar', (
      tester,
    ) async {
      final admin = _AdminFalso(tipo: 'outro');
      await abrir(tester, admin);
      await editar(tester);

      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();

      expect(admin.atualizacoes.single.tipo, isNull);
    });
  });
}
