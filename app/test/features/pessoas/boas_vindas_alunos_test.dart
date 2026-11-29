import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/pessoas/data/perfil_aluno.dart';
import 'package:grazifit_app/features/pessoas/data/perfil_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/boas_vindas_alunos.dart';

class _RepositorioFalso implements PerfilRepository {
  _RepositorioFalso({this.erro});

  final ApiException? erro;
  final saude = <({String restricaoMedica, String observacaoSaude})>[];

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
  }) async {
    saude.add((restricaoMedica: restricaoMedica, observacaoSaude: observacaoSaude));
    if (erro != null) throw erro!;
  }

  @override
  Future<void> sair() async {}
}

Future<void> _abrir(
  WidgetTester tester,
  _RepositorioFalso repositorio, {
  required VoidCallback aoConcluir,
  VoidCallback? onPular,
}) async {
  tester.view.physicalSize = const Size(430, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: TelaBoasVindasAluno(
        nomeAluno: 'Ana Beatriz',
        repository: repositorio,
        aoConcluir: aoConcluir,
        onPular: onPular,
      ),
    ),
  );
  await tester.pump();
}

Future<void> _preencher(
  WidgetTester tester, {
  String restricao = '',
  String observacoes = '',
}) async {
  await tester.enterText(find.byType(TextField).at(0), restricao);
  await tester.enterText(find.byType(TextField).at(1), observacoes);
  await tester.pump();
}

void main() {
  testWidgets('Continuar envia restrição e observação aparadas', (tester) async {
    final repositorio = _RepositorioFalso();
    var concluiu = false;
    await _abrir(tester, repositorio, aoConcluir: () => concluiu = true);

    await _preencher(
      tester,
      restricao: '  Lesão no joelho  ',
      observacoes: 'Usa losartana ',
    );
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(repositorio.saude.length, 1);
    expect(repositorio.saude.single.restricaoMedica, 'Lesão no joelho');
    expect(repositorio.saude.single.observacaoSaude, 'Usa losartana');
    expect(concluiu, isTrue);
  });

  testWidgets('Continuar com campos vazios envia vazio e conclui sem erro', (
    tester,
  ) async {
    final repositorio = _RepositorioFalso();
    var concluiu = false;
    await _abrir(tester, repositorio, aoConcluir: () => concluiu = true);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(repositorio.saude.length, 1);
    expect(repositorio.saude.single.restricaoMedica, '');
    expect(repositorio.saude.single.observacaoSaude, '');
    expect(concluiu, isTrue);
    expect(find.textContaining('Não foi possível salvar'), findsNothing);
  });

  testWidgets('Preencher depois não envia nada e conclui', (tester) async {
    final repositorio = _RepositorioFalso();
    var concluiu = false;
    var pulou = false;
    await _abrir(
      tester,
      repositorio,
      aoConcluir: () => concluiu = true,
      onPular: () => pulou = true,
    );

    await _preencher(tester, restricao: 'Lesão no joelho');
    await tester.tap(find.text('Preencher depois'));
    await tester.pumpAndSettle();

    expect(repositorio.saude, isEmpty);
    expect(pulou, isTrue);
    expect(concluiu, isTrue);
  });

  testWidgets('texto acima de 500 caracteres não é enviado', (tester) async {
    final repositorio = _RepositorioFalso();
    var concluiu = false;
    await _abrir(tester, repositorio, aoConcluir: () => concluiu = true);

    await _preencher(tester, restricao: 'a' * 501);
    expect(find.text('Use no máximo 500 caracteres.'), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(repositorio.saude, isEmpty);
    expect(concluiu, isFalse);
  });

  testWidgets('texto de 500 caracteres é enviado; emoji conta como um', (
    tester,
  ) async {
    final repositorio = _RepositorioFalso();
    var concluiu = false;
    await _abrir(tester, repositorio, aoConcluir: () => concluiu = true);

    final limite = '${'a' * 499}\u{1F600}';
    await _preencher(tester, observacoes: limite);
    expect(find.text('Use no máximo 500 caracteres.'), findsNothing);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(repositorio.saude.single.observacaoSaude, limite);
    expect(concluiu, isTrue);
  });

  testWidgets('falha ao salvar mantém a tela e não conclui', (tester) async {
    final repositorio = _RepositorioFalso(erro: const ApiException(statusCode: 500));
    var concluiu = false;
    await _abrir(tester, repositorio, aoConcluir: () => concluiu = true);

    await _preencher(tester, restricao: 'Lesão no joelho');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(repositorio.saude.length, 1);
    expect(concluiu, isFalse);
    expect(find.text('Bem-vindo(a),'), findsOneWidget);
    expect(find.textContaining('Não foi possível salvar'), findsOneWidget);
  });

}
