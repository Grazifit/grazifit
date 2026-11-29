import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/features/inicio/screens/paginas_admin.dart';
import 'package:grazifit_app/features/pessoas/data/aluno_repository.dart';
import 'package:grazifit_app/features/pessoas/data/usuarios_admin_data.dart';
import 'package:grazifit_app/features/pessoas/screens/cadastro_professor_screen.dart';
import 'package:grazifit_app/features/pessoas/screens/criar_cadastro_aluno.dart';
import 'package:grazifit_app/features/pessoas/screens/tela_usuarios_admin.dart';
import 'package:shared/dtos/aluno_criacao_dto.dart';

class _RepositorioFalso implements AlunoRepository {
  @override
  Future<int> criar(AlunoCriacaoDto aluno) async => 99;

  // Métodos da edição não são usados nestes testes.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _dados = UsuariosAdminData(
  alunos: [UsuarioAdminData(nome: 'Ana Souza', ativo: true)],
  professores: [UsuarioAdminData(nome: 'Marina Alves', ativo: true)],
);

void _telaAlta(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _abrirTela(
  WidgetTester tester, {
  VoidCallback? onNovoAluno,
  VoidCallback? onNovoProfessor,
}) async {
  _telaAlta(tester);
  await tester.pumpWidget(
    MaterialApp(
      home: TelaUsuariosAdmin(
        dados: _dados,
        estado: EstadoUsuariosAdmin.dados,
        onNovoAluno: onNovoAluno ?? () {},
        onNovoProfessor: onNovoProfessor ?? () {},
      ),
    ),
  );
}

/// Página real com a lista vinda de [buscar], chamada a cada carga.
Future<void> _abrirPagina(
  WidgetTester tester,
  Future<UsuariosAdminData> Function() buscar,
) async {
  _telaAlta(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        usuariosAdminProvider.overrideWith((ref) => buscar()),
        alunoRepositoryProvider.overrideWithValue(_RepositorioFalso()),
      ],
      child: const MaterialApp(home: PaginaUsuariosAdmin()),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _campo(String rotulo) => find.descendant(
  of: find.ancestor(of: find.text(rotulo), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);

void main() {
  group('botão de cadastro flutuante', () {
    testWidgets('aba Alunos mostra Novo aluno e não Novo professor', (
      tester,
    ) async {
      await _abrirTela(tester);

      expect(find.text('Novo aluno'), findsOneWidget);
      expect(find.text('Novo professor'), findsNothing);
      expect(find.byIcon(Icons.person_add), findsOneWidget);
    });

    testWidgets('aba Professores mostra Novo professor e não Novo aluno', (
      tester,
    ) async {
      await _abrirTela(tester);

      await tester.tap(find.text('Professores'));
      await tester.pumpAndSettle();

      expect(find.text('Novo professor'), findsOneWidget);
      expect(find.text('Novo aluno'), findsNothing);
    });

    testWidgets('toque chama o callback da categoria selecionada', (
      tester,
    ) async {
      final tocados = <String>[];
      await _abrirTela(
        tester,
        onNovoAluno: () => tocados.add('aluno'),
        onNovoProfessor: () => tocados.add('professor'),
      );

      await tester.tap(find.text('Novo aluno'));
      await tester.tap(find.text('Professores'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Novo professor'));

      expect(tocados, ['aluno', 'professor']);
    });

    testWidgets('card de cadastro e chevron não aparecem mais', (tester) async {
      await _abrirTela(tester);

      expect(find.text('Cadastrar'), findsNothing);
      expect(find.byIcon(Icons.keyboard_arrow_down), findsNothing);
    });
  });

  testWidgets('Novo aluno abre o formulário em modo criação', (tester) async {
    await _abrirPagina(tester, () async => _dados);

    await tester.tap(find.text('Novo aluno'));
    await tester.pumpAndSettle();

    final tela = tester.widget<CriarCadastroAlunoScreen>(
      find.byType(CriarCadastroAlunoScreen),
    );
    expect(tela.criacao, isTrue);
  });

  testWidgets('Novo professor abre CadastroProfessorScreen', (tester) async {
    await _abrirPagina(tester, () async => _dados);

    await tester.tap(find.text('Professores'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Novo professor'));
    await tester.pumpAndSettle();

    expect(find.byType(CadastroProfessorScreen), findsOneWidget);
  });

  group('botão de cadastro só com os dois callbacks', () {
    testWidgets('sem callbacks, não mostra botão de cadastro', (tester) async {
      _telaAlta(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: TelaUsuariosAdmin(
            dados: _dados,
            estado: EstadoUsuariosAdmin.dados,
          ),
        ),
      );

      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text('Novo aluno'), findsNothing);
      expect(find.text('Novo professor'), findsNothing);
    });

    testWidgets('com só um callback, o botão não aparece', (tester) async {
      _telaAlta(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: TelaUsuariosAdmin(
            dados: _dados,
            estado: EstadoUsuariosAdmin.dados,
            onNovoAluno: () {},
          ),
        ),
      );

      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text('Novo aluno'), findsNothing);
      expect(find.text('Novo professor'), findsNothing);
    });
  });

  testWidgets('cadastro concluído recarrega a lista com o novo aluno', (
    tester,
  ) async {
    var cargas = 0;
    await _abrirPagina(tester, () async {
      cargas++;
      return cargas == 1
          ? _dados
          : const UsuariosAdminData(
              alunos: [
                UsuarioAdminData(nome: 'Ana Souza', ativo: true),
                UsuarioAdminData(nome: 'Bruno Novo', ativo: true),
              ],
              professores: [],
            );
    });
    expect(find.text('Bruno Novo'), findsNothing);

    await tester.tap(find.text('Novo aluno'));
    await tester.pumpAndSettle();
    await tester.enterText(_campo('Nome completo'), 'Bruno Novo');
    await tester.enterText(_campo('CPF'), '52998224725');
    await tester.enterText(_campo('E-mail'), 'bruno@exemplo.com');
    await tester.enterText(_campo('Telefone'), '45999990000');
    await tester.enterText(_campo('Nascimento'), '20031995');
    await tester.enterText(_campo('Senha'), 'Senhaboa1#');
    await tester.tap(find.text('Salvar cadastro'));
    await tester.pumpAndSettle();

    expect(find.byType(CriarCadastroAlunoScreen), findsNothing);
    expect(cargas, 2);
    expect(find.text('Bruno Novo'), findsOneWidget);
  });

  testWidgets('linha de aluno com largura total e nome à esquerda', (
    tester,
  ) async {
    await _abrirTela(tester);

    final linha = find
        .ancestor(of: find.text('Ana Souza'), matching: find.byType(InkWell))
        .first;
    // ListView com 16 de margem lateral numa tela de 430.
    expect(tester.getSize(linha).width, 430 - 32);
    expect(tester.getTopLeft(linha).dx, 16);
    // Nome encostado no padding esquerdo da linha.
    expect(tester.getTopLeft(find.text('Ana Souza')).dx, 16 + 16);
  });
}
