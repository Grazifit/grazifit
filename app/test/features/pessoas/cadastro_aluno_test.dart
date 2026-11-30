import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/core/network/mensagem_erro.dart';
import 'package:grazifit_app/features/pessoas/data/aluno_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/criar_cadastro_aluno.dart';
import 'package:shared/dtos/aluno_criacao_dto.dart';

class _RepositorioFalso implements AlunoRepository {
  _RepositorioFalso({this.erro});

  final ApiException? erro;
  final recebidos = <AlunoCriacaoDto>[];

  @override
  Future<int> criar(AlunoCriacaoDto aluno) async {
    recebidos.add(aluno);
    if (erro != null) throw erro!;
    return 99;
  }

  // Métodos da edição não são usados nestes testes.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Campo de texto logo abaixo do rótulo [rotulo].
Finder _campo(String rotulo) => find.descendant(
  of: find.ancestor(of: find.text(rotulo), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);

Future<void> _abrir(
  WidgetTester tester,
  _RepositorioFalso repositorio, {
  bool criacao = true,
}) async {
  tester.view.physicalSize = const Size(430, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [alunoRepositoryProvider.overrideWithValue(repositorio)],
      child: MaterialApp(home: CriarCadastroAlunoScreen(criacao: criacao)),
    ),
  );
}

Future<void> _preencher(
  WidgetTester tester, {
  String senha = 'Senhaboa1#',
  String telefone = '45999990000',
}) async {
  await tester.enterText(_campo('Nome completo'), 'Bruno Novo');
  await tester.enterText(_campo('CPF'), '52998224725');
  await tester.enterText(_campo('E-mail'), 'bruno@exemplo.com');
  await tester.enterText(_campo('Telefone'), telefone);
  await tester.enterText(_campo('Nascimento'), '20031995');
  await tester.enterText(_campo('Senha'), senha);
}

Future<void> _salvar(WidgetTester tester) async {
  await tester.tap(find.text('Salvar cadastro'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('dica de nascimento mostra só dd/mm/aaaa', (tester) async {
    await _abrir(tester, _RepositorioFalso());
    await tester.tap(_campo('Nascimento'));
    await tester.pump();

    expect(find.text('dd/mm/aaaa'), findsOneWidget);
    expect(find.textContaining('anterior a hoje'), findsNothing);
  });

  group('o app bloqueia o envio e mostra o erro no campo', () {
    for (final senha in ['1234567', '1234567890123']) {
      testWidgets('senha com ${senha.length} caracteres', (tester) async {
        final repositorio = _RepositorioFalso();
        await _abrir(tester, repositorio);
        await _preencher(tester, senha: senha);

        await _salvar(tester);

        expect(
          find.text('Senha deve ter de 8 a 12 caracteres.'),
          findsOneWidget,
        );
        expect(repositorio.recebidos, isEmpty);
      });
    }

    testWidgets('senha sem letra maiúscula', (tester) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio);
      await _preencher(tester, senha: 'senhaboa1#');

      await _salvar(tester);

      expect(
        find.text('Senha deve ter ao menos 1 letra maiúscula.'),
        findsOneWidget,
      );
      expect(repositorio.recebidos, isEmpty);
    });

    testWidgets('senha sem caractere especial', (tester) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio);
      await _preencher(tester, senha: 'Senhaboa12');

      await _salvar(tester);

      expect(
        find.text('Senha deve ter ao menos 1 caractere especial.'),
        findsOneWidget,
      );
      expect(repositorio.recebidos, isEmpty);
    });

    testWidgets('telefone vazio', (tester) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio);
      await _preencher(tester, telefone: '');

      await _salvar(tester);

      expect(find.text('Telefone obrigatório'), findsOneWidget);
      expect(repositorio.recebidos, isEmpty);
    });

    testWidgets('endereço parcial', (tester) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio);
      await _preencher(tester);
      await tester.tap(find.text('Endereço'));
      await tester.pumpAndSettle();
      await tester.enterText(_campo('CEP'), '85800000');

      await _salvar(tester);

      // Rua, número, bairro e cidade.
      expect(find.text('Obrigatório'), findsNWidgets(4));
      expect(find.text('Use a sigla (ex.: PR)'), findsOneWidget);
      expect(repositorio.recebidos, isEmpty);
    });
  });

  group('envio de POST /aluno', () {
    testWidgets('sem endereço envia o corpo do contrato, sem endereco', (
      tester,
    ) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio);
      await _preencher(tester);

      await _salvar(tester);

      expect(repositorio.recebidos.single.toJson(), {
        'cpf': '52998224725',
        'senha': 'Senhaboa1#',
        'nome': 'Bruno Novo',
        'telefone': '(45) 99999-0000',
        'email': 'bruno@exemplo.com',
        'data_nascimento': '1995-03-20',
      });
    });

    testWidgets('endereço completo vai como objeto endereco', (tester) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio);
      await _preencher(tester);
      await tester.tap(find.text('Endereço'));
      await tester.pumpAndSettle();
      await tester.enterText(_campo('CEP'), '85800000');
      await tester.enterText(_campo('Rua'), 'Rua das Flores');
      await tester.enterText(_campo('Número'), '100');
      await tester.enterText(_campo('Bairro'), 'Centro');
      await tester.enterText(_campo('Cidade'), 'Cascavel');
      await tester.enterText(_campo('UF'), 'pr');

      await _salvar(tester);

      expect(repositorio.recebidos.single.toJson()['endereco'], {
        'rua': 'Rua das Flores',
        'numero': '100',
        'bairro': 'Centro',
        'cidade': 'Cascavel',
        'uf': 'PR',
        'cep': '85800000',
        'pais': 'Brasil',
      });
    });

    testWidgets('sucesso fecha a tela devolvendo true', (tester) async {
      final repositorio = _RepositorioFalso();
      Object? resultado;
      tester.view.physicalSize = const Size(430, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [alunoRepositoryProvider.overrideWithValue(repositorio)],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    resultado = await Navigator.of(context).push<Object?>(
                      MaterialPageRoute<Object?>(
                        builder: (_) =>
                            const CriarCadastroAlunoScreen(criacao: true),
                      ),
                    );
                  },
                  child: const Text('abrir'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await _preencher(tester);

      await _salvar(tester);

      expect(find.byType(CriarCadastroAlunoScreen), findsNothing);
      expect(resultado, isTrue);
      expect(find.text('Aluno cadastrado.'), findsOneWidget);
    });
  });

  group('erro de endereco mostra o rotulo do campo', () {
    testWidgets('UF fora das siglas mostra UF, sem o nome tecnico', (
      tester,
    ) async {
      final repositorio = _RepositorioFalso();
      await _abrir(tester, repositorio);
      await _preencher(tester);
      await tester.tap(find.text('Endereço'));
      await tester.pumpAndSettle();
      await tester.enterText(_campo('CEP'), '85800000');
      await tester.enterText(_campo('Rua'), 'Rua das Flores');
      await tester.enterText(_campo('Número'), '100');
      await tester.enterText(_campo('Bairro'), 'Centro');
      await tester.enterText(_campo('Cidade'), 'Cascavel');
      await tester.enterText(_campo('UF'), 'XX');

      await _salvar(tester);

      expect(repositorio.recebidos, isEmpty);
      expect(find.text('Confira o campo: UF.'), findsOneWidget);
      expect(find.textContaining('endereco.'), findsNothing);
    });
  });

  group('erro do backend mostra o texto do código', () {
    for (final erro in const [
      ApiException(
        statusCode: 409,
        codigo: 'CPF_EM_USO',
        mensagem: 'duplicate key value violates unique constraint',
        campo: 'cpf',
      ),
      ApiException(
        statusCode: 400,
        codigo: 'CAMPO_INVALIDO',
        mensagem: 'Deve ter 8 digitos, sem mascara.',
        campo: 'endereco.cep',
      ),
      ApiException(codigo: 'REDE'),
    ]) {
      testWidgets('${erro.codigo}', (tester) async {
        final repositorio = _RepositorioFalso(erro: erro);
        await _abrir(tester, repositorio);
        await _preencher(tester);

        await _salvar(tester);

        expect(repositorio.recebidos, hasLength(1));
        expect(find.text(mensagemDoErro(erro)), findsOneWidget);
        if (erro.mensagem != null) {
          expect(find.text(erro.mensagem!), findsNothing);
        }
        expect(find.byType(CriarCadastroAlunoScreen), findsOneWidget);
      });
    }
  });

  group('atalhos de senha e avaliação por modo', () {
    testWidgets('criação oculta Redefinir senha e Avaliação física', (
      tester,
    ) async {
      await _abrir(tester, _RepositorioFalso());

      expect(find.text('Redefinir senha'), findsNothing);
      expect(find.text('Avaliação física'), findsNothing);
      expect(find.text('Inativar'), findsNothing);
      expect(find.text('Reativar'), findsNothing);
      expect(find.text('Excluir'), findsNothing);
    });

    testWidgets('edição mantém Redefinir senha e Avaliação física', (
      tester,
    ) async {
      await _abrir(tester, _RepositorioFalso(), criacao: false);

      expect(find.text('Redefinir senha'), findsOneWidget);
      expect(find.text('Avaliação física'), findsOneWidget);
    });
  });
}
