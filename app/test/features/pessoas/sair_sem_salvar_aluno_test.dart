import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/features/pessoas/data/aluno_cadastro.dart';
import 'package:grazifit_app/features/pessoas/data/aluno_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/criar_cadastro_aluno.dart';
import 'package:shared/dtos/aluno_criacao_dto.dart';

const _endereco = {
  'rua': 'Rua das Flores',
  'numero': '100',
  'bairro': 'Centro',
  'cidade': 'Cascavel',
  'uf': 'PR',
  'cep': '85800000',
  'pais': 'Brasil',
};

/// Repositório em memória que registra cada PATCH (mock HTTP da edição).
class _AlunoFalso implements AlunoRepository {
  final atualizacoes = <Map<String, Object?>>[];

  @override
  Future<int> criar(AlunoCriacaoDto aluno) async => 99;

  @override
  Future<AlunoCadastro> buscar(int idAluno) async => AlunoCadastro(
        id: idAluno,
        nome: 'Ana Souza',
        email: 'ana@exemplo.com',
        telefone: '45999990000',
        ativo: true,
        cpf: '52998224725',
        dataNascimento: '1995-03-20',
        endereco: _endereco,
      );

  @override
  Future<void> atualizar(
    int idAluno, {
    required String nome,
    required String cpf,
    required String email,
    required String telefone,
    required String dataNascimento,
    Map<String, dynamic>? endereco,
    bool removerEndereco = false,
  }) async {
    atualizacoes.add({
      'id': idAluno,
      'nome': nome,
      'email': email,
      'endereco': endereco,
    });
  }

  @override
  Future<void> alterarStatus(int idAluno, {required bool ativo}) async {}

  @override
  Future<void> excluir(int idAluno) async {}

  @override
  Future<void> redefinirSenha(int idAluno, String senha) async {}
}

/// Edição abre por um botão, para que o voltar tenha rota anterior.
Future<void> _abrirEdicao(WidgetTester tester, _AlunoFalso repositorio) async {
  tester.view.physicalSize = const Size(430, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [alunoRepositoryProvider.overrideWithValue(repositorio)],
      child: MaterialApp(
        home: Builder(
          builder: (contexto) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(contexto).push(
                  MaterialPageRoute(
                    builder: (_) => const CriarCadastroAlunoScreen(idAluno: 7),
                  ),
                ),
                child: const Text('Abrir tela'),
              ),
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
      of: find.ancestor(of: find.text(rotulo), matching: find.byType(Column))
          .first,
      matching: find.byType(TextFormField),
    );

Future<void> _editarNome(WidgetTester tester, String nome) async {
  await tester.enterText(_campo('Nome completo'), nome);
  await tester.pump();
}

Future<void> _voltarPelaSeta(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.arrow_back));
  await tester.pumpAndSettle();
}

Future<void> _salvar(WidgetTester tester) async {
  await tester.tap(find.text('Salvar cadastro'));
  await tester.pumpAndSettle();
}

final _tituloModal = find.text('Descartar alterações?');
final _tela = find.text('Cadastro de aluno');

void main() {
  group('voltar na edição sem alteração', () {
    testWidgets('volta direto, sem modal e sem PATCH', (tester) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);

      await _voltarPelaSeta(tester);

      expect(_tela, findsNothing);
      expect(_tituloModal, findsNothing);
      expect(repositorio.atualizacoes, isEmpty);
    });

    testWidgets('gesto do sistema também volta direto', (tester) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(_tela, findsNothing);
      expect(_tituloModal, findsNothing);
    });

    testWidgets('campo alterado e digitado de volta ao original não conta', (
      tester,
    ) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);

      await _editarNome(tester, 'Ana Souza X');
      await _editarNome(tester, 'Ana Souza');
      await _voltarPelaSeta(tester);

      expect(_tela, findsNothing);
      expect(_tituloModal, findsNothing);
    });

    testWidgets('depois de salvar, voltar não pergunta', (tester) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);
      await _editarNome(tester, 'Ana Lima');
      await _salvar(tester);
      expect(repositorio.atualizacoes, hasLength(1));

      await _voltarPelaSeta(tester);

      expect(_tituloModal, findsNothing);
      expect(_tela, findsNothing);
      expect(repositorio.atualizacoes, hasLength(1));
    });
  });

  group('voltar na edição com alteração', () {
    testWidgets('abre o modal "Descartar alterações?" com as duas ações', (
      tester,
    ) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);
      await _editarNome(tester, 'Ana Lima');

      await _voltarPelaSeta(tester);

      expect(_tituloModal, findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('Sair sem salvar'), findsOneWidget);
      expect(_tela, findsOneWidget);
      expect(repositorio.atualizacoes, isEmpty);
    });

    testWidgets('gesto do sistema também abre o modal', (tester) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);
      await _editarNome(tester, 'Ana Lima');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(_tituloModal, findsOneWidget);
      expect(_tela, findsOneWidget);
    });

    testWidgets('alteração só no endereço também abre o modal', (tester) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);
      await tester.enterText(_campo('Rua'), 'Rua Nova');
      await tester.pump();

      await _voltarPelaSeta(tester);

      expect(_tituloModal, findsOneWidget);
    });

    testWidgets('Cancelar mantém a tela e a edição, sem PATCH', (tester) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);
      await _editarNome(tester, 'Ana Lima');
      await _voltarPelaSeta(tester);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(_tituloModal, findsNothing);
      expect(_tela, findsOneWidget);
      expect(
        tester.widget<TextFormField>(_campo('Nome completo')).controller!.text,
        'Ana Lima',
      );
      expect(repositorio.atualizacoes, isEmpty);
    });

    testWidgets('Sair sem salvar fecha a tela sem PATCH', (tester) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);
      await _editarNome(tester, 'Ana Lima');
      await _voltarPelaSeta(tester);

      await tester.tap(find.text('Sair sem salvar'));
      await tester.pumpAndSettle();

      expect(_tituloModal, findsNothing);
      expect(_tela, findsNothing);
      expect(repositorio.atualizacoes, isEmpty);
    });

    testWidgets('tocar fora do modal mantém a tela', (tester) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);
      await _editarNome(tester, 'Ana Lima');
      await _voltarPelaSeta(tester);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(_tituloModal, findsNothing);
      expect(_tela, findsOneWidget);
      expect(repositorio.atualizacoes, isEmpty);
    });
  });
}
