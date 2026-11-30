import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/pessoas/data/perfil_aluno.dart';
import 'package:grazifit_app/features/pessoas/data/perfil_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/editar_perfil_aluno.dart';

const _perfil = PerfilAluno(
  nome: 'Ana Beatriz Ramos',
  desde: '12/03/2025',
  email: 'ana.ramos@exemplo.com',
  telefone: '45990000000',
  cpf: '52998224725',
  nascimento: '14/07/1996',
);

const _enderecoSalvo = {
  'rua': 'Rua XV de Novembro',
  'numero': '100',
  'bairro': 'Centro',
  'cidade': 'Curitiba',
  'uf': 'PR',
  'cep': '80000000',
  'pais': 'Brasil',
};

PerfilAluno _perfilComEndereco() => PerfilAluno(
  nome: _perfil.nome,
  desde: _perfil.desde,
  email: _perfil.email,
  telefone: _perfil.telefone,
  cpf: _perfil.cpf,
  nascimento: _perfil.nascimento,
  endereco: _enderecoSalvo,
);

class _RepositorioFalso implements PerfilRepository {
  _RepositorioFalso({this.erro});

  final ApiException? erro;
  final chamadas = <
    ({
      String telefone,
      Map<String, dynamic>? endereco,
      bool removerEndereco,
      String? restricaoMedica,
      String? observacaoSaude,
    })
  >[];

  @override
  Future<PerfilAluno> buscarPerfil() => throw UnimplementedError();

  @override
  Future<void> atualizarPerfil({
    required String telefone,
    Map<String, dynamic>? endereco,
    bool removerEndereco = false,
    String? restricaoMedica,
    String? observacaoSaude,
  }) async {
    chamadas.add((
      telefone: telefone,
      endereco: endereco,
      removerEndereco: removerEndereco,
      restricaoMedica: restricaoMedica,
      observacaoSaude: observacaoSaude,
    ));
    if (erro != null) throw erro!;
  }

  @override
  Future<void> atualizarSaude({
    required String restricaoMedica,
    required String observacaoSaude,
  }) async {}

  @override
  Future<void> sair() async {}
}

/// Abre a tela a partir de um botão, para que o `pop` ao salvar tenha rota
/// anterior.
Future<void> _abrir(
  WidgetTester tester,
  _RepositorioFalso repositorio, {
  PerfilAluno perfil = _perfil,
}) async {
  tester.view.physicalSize = const Size(430, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (contexto) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.of(contexto).push(
                MaterialPageRoute(
                  builder: (_) => EditarPerfilAlunoScreen(
                    perfil: perfil,
                    repository: repositorio,
                  ),
                ),
              ),
              child: const Text('Abrir tela'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir tela'));
  await tester.pumpAndSettle();
}

/// Campo de texto logo abaixo do rótulo [rotulo].
Finder _campo(String rotulo) => find.descendant(
  of: find.ancestor(of: find.text(rotulo), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);

/// Campo de texto editável cujo conteúdo é [valor].
Finder _editavelCom(String valor) => find.byWidgetPredicate(
  (w) => w is EditableText && w.controller.text == valor,
);

PerfilAluno _perfilComSaude() => PerfilAluno(
  nome: _perfil.nome,
  desde: _perfil.desde,
  email: _perfil.email,
  telefone: _perfil.telefone,
  cpf: _perfil.cpf,
  nascimento: _perfil.nascimento,
  restricaoMedica: 'Lesão no joelho',
  observacoesSaude: 'Usa losartana',
);

Future<void> _preencherEndereco(WidgetTester tester) async {
  await tester.tap(find.text('Endereço'));
  await tester.pumpAndSettle();
  await tester.enterText(_campo('CEP'), '80000000');
  await tester.enterText(_campo('Rua'), 'Rua XV de Novembro');
  await tester.enterText(_campo('Número'), '100');
  await tester.enterText(_campo('Bairro'), 'Centro');
  await tester.enterText(_campo('Cidade'), 'Curitiba');
  await tester.enterText(_campo('UF'), 'PR');
}

Future<void> _salvar(WidgetTester tester) async {
  await tester.tap(find.text('Salvar alterações'));
  await tester.pumpAndSettle();
}

void main() {
  group('campos da tela', () {
    testWidgets('telefone é editável', (tester) async {
      await _abrir(tester, _RepositorioFalso());

      await tester.enterText(_campo('Telefone'), '45988887777');
      await tester.pump();

      expect(_editavelCom('45988887777'), findsOneWidget);
    });

    testWidgets('endereço é editável', (tester) async {
      await _abrir(tester, _RepositorioFalso());

      await _preencherEndereco(tester);

      expect(_editavelCom('Rua XV de Novembro'), findsOneWidget);
      expect(_editavelCom('PR'), findsOneWidget);
    });

    testWidgets('nome, e-mail, CPF e nascimento aparecem em leitura', (
      tester,
    ) async {
      await _abrir(tester, _RepositorioFalso());

      for (final valor in [
        _perfil.nome,
        _perfil.email,
        '529.982.247-25',
        _perfil.nascimento,
      ]) {
        expect(find.text(valor), findsOneWidget);
        expect(_editavelCom(valor), findsNothing);
      }
      expect(find.text('Alteração pela academia'), findsNWidgets(4));
    });

    testWidgets('não há campo de nova senha', (tester) async {
      await _abrir(tester, _RepositorioFalso());

      expect(find.text('Nova senha'), findsNothing);
      expect(find.textContaining('senha'), findsNothing);
    });
  });

  group('salvar', () {
    testWidgets('envia telefone e endereço', (tester) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio);

      await tester.enterText(_campo('Telefone'), '45988887777');
      await _preencherEndereco(tester);
      await _salvar(tester);

      expect(repositorio.chamadas, hasLength(1));
      final enviado = repositorio.chamadas.single;
      expect(enviado.telefone, '45988887777');
      expect(enviado.endereco, {
        'rua': 'Rua XV de Novembro',
        'numero': '100',
        'bairro': 'Centro',
        'cidade': 'Curitiba',
        'uf': 'PR',
        'cep': '80000000',
        'pais': 'Brasil',
      });
    });

    testWidgets('sem endereço preenchido, não envia endereço', (tester) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio);

      await _salvar(tester);

      expect(repositorio.chamadas.single.telefone, _perfil.telefone);
      expect(repositorio.chamadas.single.endereco, isNull);
      expect(repositorio.chamadas.single.removerEndereco, isFalse);
    });
  });

  group('endereço atual', () {
    testWidgets('pré-preenche o endereço salvo', (tester) async {
      await _abrir(tester, _RepositorioFalso(), perfil: _perfilComEndereco());

      expect(_editavelCom('Rua XV de Novembro'), findsOneWidget);
      expect(_editavelCom('100'), findsOneWidget);
      expect(_editavelCom('Curitiba'), findsOneWidget);
      expect(_editavelCom('PR'), findsOneWidget);
      expect(_editavelCom('80000-000'), findsOneWidget);
    });

    testWidgets('sem endereço, o campo Rua fica vazio', (tester) async {
      await _abrir(tester, _RepositorioFalso());

      // Bloco recolhido: os widgets existem, mas fora do skipOffstage padrão.
      final colunaDaRua = find.ancestor(
        of: find.text('Rua', skipOffstage: false),
        matching: find.byType(Column, skipOffstage: false),
      );
      final rua = tester.widget<EditableText>(
        find
            .descendant(
              of: colunaDaRua.first,
              matching: find.byType(EditableText, skipOffstage: false),
            )
            .first,
      );
      expect(rua.controller.text, isEmpty);
    });

    testWidgets('salvar sem alterar envia o endereço atual', (tester) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio, perfil: _perfilComEndereco());

      await _salvar(tester);

      expect(repositorio.chamadas.single.endereco, _enderecoSalvo);
    });

    testWidgets('cidade alterada é enviada no lugar da atual', (tester) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio, perfil: _perfilComEndereco());

      await tester.enterText(_campo('Cidade'), 'Londrina');
      await _salvar(tester);

      expect(repositorio.chamadas.single.endereco, {
        ..._enderecoSalvo,
        'cidade': 'Londrina',
      });
    });

    testWidgets('apagar todos os campos do endereço salvo pede a remoção', (
      tester,
    ) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio, perfil: _perfilComEndereco());

      for (final rotulo in const [
        'CEP',
        'Rua',
        'Número',
        'Bairro',
        'Cidade',
        'UF',
      ]) {
        await tester.enterText(_campo(rotulo), '');
      }
      await _salvar(tester);

      expect(repositorio.chamadas.single.endereco, isNull);
      expect(repositorio.chamadas.single.removerEndereco, isTrue);
    });

    testWidgets('sem endereço salvo, deixar vazio não pede remoção', (
      tester,
    ) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio);

      await _salvar(tester);

      expect(repositorio.chamadas.single.removerEndereco, isFalse);
    });
  });

  group('saúde', () {
    testWidgets('restrição e observação aparecem pré-preenchidas', (
      tester,
    ) async {
      await _abrir(tester, _RepositorioFalso(), perfil: _perfilComSaude());

      expect(find.text('Informações de saúde'), findsOneWidget);
      expect(_editavelCom('Lesão no joelho'), findsOneWidget);
      expect(_editavelCom('Usa losartana'), findsOneWidget);
    });

    testWidgets('salvar envia telefone, endereço e saúde', (tester) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio, perfil: _perfilComSaude());

      await tester.enterText(_campo('Telefone'), '45988887777');
      await tester.enterText(
        _campo('Restrição médica'),
        '  Cirurgia no ombro  ',
      );
      await _salvar(tester);

      final enviado = repositorio.chamadas.single;
      expect(enviado.telefone, '45988887777');
      expect(enviado.endereco, isNull);
      expect(enviado.restricaoMedica, 'Cirurgia no ombro');
      expect(enviado.observacaoSaude, 'Usa losartana');
    });

    testWidgets('texto de 500 caracteres é aceito', (tester) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio);

      await tester.enterText(_campo('Observações de saúde'), 'a' * 500);
      await _salvar(tester);

      expect(repositorio.chamadas.single.observacaoSaude, 'a' * 500);
    });

    testWidgets('texto acima de 500 caracteres bloqueia o salvamento', (
      tester,
    ) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio);

      await tester.enterText(_campo('Observações de saúde'), 'a' * 501);
      await tester.pump();
      expect(find.text('501/500'), findsOneWidget);

      await _salvar(tester);

      expect(repositorio.chamadas, isEmpty);
      expect(find.text('Use no máximo 500 caracteres.'), findsOneWidget);
      expect(find.text('Salvar alterações'), findsOneWidget);
    });

    testWidgets('campos de saúde vazios são aceitos', (tester) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio, perfil: _perfilComSaude());

      await tester.enterText(_campo('Restrição médica'), '');
      await tester.enterText(_campo('Observações de saúde'), '');
      await _salvar(tester);

      expect(repositorio.chamadas.single.restricaoMedica, '');
      expect(repositorio.chamadas.single.observacaoSaude, '');
      expect(find.text('Use no máximo 500 caracteres.'), findsNothing);
    });
  });

  group('erros do backend', () {
    testWidgets('403 mostra a mensagem do tratador, não a do servidor', (
      tester,
    ) async {
      final repositorio = _RepositorioFalso(
        erro: const ApiException(
          statusCode: 403,
          codigo: 'ACESSO_NEGADO',
          mensagem: 'Campo travado pelo servidor',
        ),
      );
      await _abrir(tester, repositorio);

      await _salvar(tester);

      expect(
        find.text('Você não tem permissão para esta ação.'),
        findsOneWidget,
      );
      expect(find.text('Campo travado pelo servidor'), findsNothing);
      expect(find.text('Salvar alterações'), findsOneWidget);
    });

    testWidgets('CAMPO_INVALIDO de telefone mostra o erro no campo', (
      tester,
    ) async {
      final repositorio = _RepositorioFalso(
        erro: const ApiException(
          statusCode: 400,
          codigo: 'CAMPO_INVALIDO',
          campo: 'telefone',
          mensagem: 'Deve ser um texto nao vazio.',
        ),
      );
      await _abrir(tester, repositorio);

      await _salvar(tester);

      expect(find.text('Confira o campo: telefone.'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('CAMPO_INVALIDO de endereço mostra o erro abaixo do endereço', (
      tester,
    ) async {
      final repositorio = _RepositorioFalso(
        erro: const ApiException(
          statusCode: 400,
          codigo: 'CAMPO_INVALIDO',
          campo: 'endereco.cep',
          mensagem: 'Deve ter 8 digitos, sem mascara.',
        ),
      );
      await _abrir(tester, repositorio);

      await _salvar(tester);

      expect(find.text('Confira o campo: endereco.cep.'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });
  });
}
