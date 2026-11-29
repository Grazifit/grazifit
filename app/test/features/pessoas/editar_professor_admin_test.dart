import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/dialogo_confirmacao.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/core/network/mensagem_erro.dart';
import 'package:grazifit_app/core/utils/formatadores.dart';
import 'package:grazifit_app/features/inicio/screens/paginas_admin.dart';
import 'package:grazifit_app/features/pessoas/data/professor_repository.dart';
import 'package:grazifit_app/features/pessoas/data/usuarios_admin_data.dart';
import 'package:grazifit_app/features/pessoas/screens/editar_professor_admin_screen.dart';
import 'package:grazifit_app/features/pessoas/screens/tela_usuarios_admin.dart';

const _endereco = {
  'rua': 'Rua das Flores',
  'numero': '100',
  'bairro': 'Centro',
  'cidade': 'Cascavel',
  'uf': 'PR',
  'cep': '85800000',
  'pais': 'Brasil',
};

const _senhaValida = 'Abcdef1!';

/// Guarda o professor em memória e registra cada chamada do admin.
class _ProfessorFalso implements ProfessorRepository {
  _ProfessorFalso({
    this.erroBuscar,
    this.erroAtualizar,
    this.erroExcluir,
    this.erroSenha,
  });

  ApiException? erroBuscar;
  ApiException? erroAtualizar;
  ApiException? erroExcluir;
  ApiException? erroSenha;

  bool ativo = true;
  int buscas = 0;
  final atualizacoes =
      <({String nome, String email, Map<String, dynamic>? endereco})>[];
  final status = <bool>[];
  final exclusoes = <int>[];
  final senhas = <String>[];

  Professor get _professor => Professor(
    idProfessor: 3,
    nome: 'Marina Alves',
    email: 'marina@exemplo.com',
    telefone: '45999990000',
    status: ativo,
    cpf: '52998224725',
    endereco: _endereco,
  );

  @override
  Future<Professor> criar({
    required String nome,
    required String cpf,
    required String email,
    required String senha,
    required String telefone,
    Map<String, dynamic>? endereco,
  }) async => _professor;

  @override
  Future<Professor> buscar(int idProfessor) async {
    buscas++;
    final erro = erroBuscar;
    if (erro != null) throw erro;
    return _professor;
  }

  @override
  Future<Professor> atualizar(
    int idProfessor, {
    required String nome,
    required String telefone,
    String? email,
    Map<String, dynamic>? endereco,
  }) async {
    atualizacoes.add((nome: nome, email: email ?? '', endereco: endereco));
    if (erroAtualizar != null) throw erroAtualizar!;
    return _professor;
  }

  @override
  Future<void> alterarStatus(int idProfessor, {required bool ativo}) async {
    status.add(ativo);
    this.ativo = ativo;
  }

  @override
  Future<void> redefinirSenha(int idProfessor, String senha) async {
    senhas.add(senha);
    if (erroSenha != null) throw erroSenha!;
  }

  @override
  Future<void> excluir(int idProfessor) async {
    exclusoes.add(idProfessor);
    if (erroExcluir != null) throw erroExcluir!;
  }
}

void _telaAlta(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Campo de texto logo abaixo do rótulo [rotulo].
Finder _campo(String rotulo) => find.descendant(
  of: find.ancestor(of: find.text(rotulo), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);

String _texto(WidgetTester tester, String rotulo) =>
    tester.widget<TextFormField>(_campo(rotulo)).controller!.text;

/// Abre a edição do professor 3 dentro de um host que guarda o resultado.
Future<void> _abrirEdicao(
  WidgetTester tester,
  _ProfessorFalso repositorio, {
  void Function(bool?)? aoFechar,
}) async {
  _telaAlta(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [professorRepositoryProvider.overrideWithValue(repositorio)],
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                final r = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) =>
                        const EditarProfessorAdminScreen(idProfessor: 3),
                  ),
                );
                aoFechar?.call(r);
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
}

/// Página real da aba Usuários, com o professor 3 na aba Professores.
Future<void> _abrirPagina(
  WidgetTester tester,
  _ProfessorFalso repositorio,
) async {
  _telaAlta(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        usuariosAdminProvider.overrideWith(
          (ref) async => const UsuariosAdminData(
            alunos: [],
            professores: [
              UsuarioAdminData(id: 3, nome: 'Marina Alves', ativo: true),
            ],
          ),
        ),
        professorRepositoryProvider.overrideWithValue(repositorio),
      ],
      child: const MaterialApp(home: PaginaUsuariosAdmin()),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Professores'));
  await tester.pumpAndSettle();
}

/// Botão de confirmação do diálogo aberto, pelo texto da ação.
Finder _acaoDoDialogo(String acao) => find.descendant(
  of: find.byKey(chaveDialogoConfirmacao),
  matching: find.text(acao),
);

void main() {
  group('toque no professor', () {
    testWidgets('abre a edição pelo id, sem resumo', (tester) async {
      final chamados = <int>[];
      _telaAlta(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: TelaUsuariosAdmin(
            categoria: CategoriaUsuariosAdmin.professores,
            dados: const UsuariosAdminData(
              alunos: [],
              professores: [
                UsuarioAdminData(id: 3, nome: 'Marina Alves', ativo: true),
              ],
            ),
            estado: EstadoUsuariosAdmin.dados,
            onAbrirProfessor: chamados.add,
          ),
        ),
      );
      await tester.tap(find.text('Marina Alves'));
      await tester.pumpAndSettle();

      expect(chamados, [3]);
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('na página Usuários, a aba Professores abre a edição', (
      tester,
    ) async {
      final repositorio = _ProfessorFalso();
      await _abrirPagina(tester, repositorio);

      await tester.tap(find.text('Marina Alves'));
      await tester.pumpAndSettle();

      expect(find.byType(EditarProfessorAdminScreen), findsOneWidget);
      expect(repositorio.buscas, 1);
    });
  });

  group('carga da tela', () {
    testWidgets('mostra nome, CPF, e-mail, telefone, endereço e situação', (
      tester,
    ) async {
      await _abrirEdicao(tester, _ProfessorFalso());

      expect(_texto(tester, 'Nome completo'), 'Marina Alves');
      expect(_texto(tester, 'CPF'), Formatadores.cpf('52998224725'));
      expect(_texto(tester, 'E-mail'), 'marina@exemplo.com');
      expect(_texto(tester, 'Telefone'), Formatadores.telefone('45999990000'));
      expect(_texto(tester, 'Rua'), 'Rua das Flores');
      expect(_texto(tester, 'Cidade'), 'Cascavel');
      expect(find.text('Professor ativo'), findsOneWidget);
    });

    testWidgets('falha ao carregar mostra o texto do código', (tester) async {
      final repositorio = _ProfessorFalso(
        erroBuscar: const ApiException(codigo: 'PROFESSOR_NAO_ENCONTRADO'),
      );
      await _abrirEdicao(tester, repositorio);

      expect(
        find.text(mensagemDoErro(repositorio.erroBuscar!)),
        findsOneWidget,
      );
      expect(find.text('Tentar novamente'), findsOneWidget);
    });
  });

  group('salvar', () {
    testWidgets('envia os dados e fecha a tela com true', (tester) async {
      final repositorio = _ProfessorFalso();
      bool? resultado;
      await _abrirEdicao(tester, repositorio, aoFechar: (r) => resultado = r);

      await tester.enterText(_campo('Nome completo'), 'Marina Souza');
      await tester.tap(find.text('Salvar cadastro'));
      await tester.pumpAndSettle();

      expect(repositorio.atualizacoes.single.nome, 'Marina Souza');
      expect(repositorio.atualizacoes.single.email, 'marina@exemplo.com');
      expect(
        repositorio.atualizacoes.single.endereco?['rua'],
        'Rua das Flores',
      );
      expect(resultado, isTrue);
      expect(find.byType(EditarProfessorAdminScreen), findsNothing);
    });

    testWidgets('erro de rede mostra o texto e não fecha a tela', (
      tester,
    ) async {
      final repositorio = _ProfessorFalso(
        erroAtualizar: const ApiException(codigo: 'REDE'),
      );
      await _abrirEdicao(tester, repositorio);

      await tester.tap(find.text('Salvar cadastro'));
      await tester.pumpAndSettle();

      expect(find.byType(EditarProfessorAdminScreen), findsOneWidget);
      expect(find.text(mensagemErroGeral), findsOneWidget);
    });

    testWidgets('e-mail em uso mostra o texto do código', (tester) async {
      final repositorio = _ProfessorFalso(
        erroAtualizar: const ApiException(codigo: 'EMAIL_EM_USO'),
      );
      await _abrirEdicao(tester, repositorio);

      await tester.tap(find.text('Salvar cadastro'));
      await tester.pumpAndSettle();

      expect(find.byType(EditarProfessorAdminScreen), findsOneWidget);
      expect(find.text('E-mail já cadastrado.'), findsOneWidget);
    });

    testWidgets('apagar o endereço salvo não é enviado', (tester) async {
      final repositorio = _ProfessorFalso();
      await _abrirEdicao(tester, repositorio);

      for (final rotulo in ['Rua', 'Número', 'Bairro', 'Cidade', 'UF', 'CEP']) {
        await tester.enterText(_campo(rotulo), '');
      }
      await tester.tap(find.text('Salvar cadastro'));
      await tester.pumpAndSettle();

      expect(repositorio.atualizacoes, isEmpty);
      expect(
        find.text(
          'Não é possível apagar o endereço do professor. Altere os campos.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a lista é recarregada na página 1 após salvar', (
      tester,
    ) async {
      var construcoes = 0;
      final repositorio = _ProfessorFalso();
      _telaAlta(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            usuariosAdminProvider.overrideWith((ref) async {
              construcoes++;
              return const UsuariosAdminData(
                alunos: [],
                professores: [
                  UsuarioAdminData(id: 3, nome: 'Marina Alves', ativo: true),
                ],
              );
            }),
            professorRepositoryProvider.overrideWithValue(repositorio),
          ],
          child: const MaterialApp(home: PaginaUsuariosAdmin()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Professores'));
      await tester.pumpAndSettle();
      final antes = construcoes;

      await tester.tap(find.text('Marina Alves'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar cadastro'));
      await tester.pumpAndSettle();

      expect(construcoes, greaterThan(antes));
      expect(find.byType(PaginaUsuariosAdmin), findsOneWidget);
    });
  });

  group('situação', () {
    testWidgets('inativar pede confirmação e envia status false', (
      tester,
    ) async {
      final repositorio = _ProfessorFalso();
      await _abrirEdicao(tester, repositorio);

      await tester.tap(find.text('Inativar'));
      await tester.pumpAndSettle();
      await tester.tap(_acaoDoDialogo('Inativar'));
      await tester.pumpAndSettle();

      expect(repositorio.status, [false]);
      expect(find.text('Professor inativo'), findsOneWidget);
    });

    testWidgets('cancelar a confirmação não altera a situação', (tester) async {
      final repositorio = _ProfessorFalso();
      await _abrirEdicao(tester, repositorio);

      await tester.tap(find.text('Inativar'));
      await tester.pumpAndSettle();
      await tester.tap(_acaoDoDialogo('Voltar'));
      await tester.pumpAndSettle();

      expect(repositorio.status, isEmpty);
      expect(find.text('Professor ativo'), findsOneWidget);
    });

    testWidgets('ativar e inativar usam o diálogo de confirmação do projeto', (
      tester,
    ) async {
      await _abrirEdicao(tester, _ProfessorFalso());

      await tester.tap(find.text('Inativar'));
      await tester.pumpAndSettle();
      expect(find.byKey(chaveDialogoConfirmacao), findsOneWidget);
      await tester.tap(_acaoDoDialogo('Voltar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      expect(find.byKey(chaveDialogoConfirmacao), findsOneWidget);
    });
  });

  group('senha', () {
    testWidgets('redefine por nova senha confirmada e não mostra o texto', (
      tester,
    ) async {
      final repositorio = _ProfessorFalso();
      await _abrirEdicao(tester, repositorio);

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      final dialogo = find.byType(Form).last;
      await tester.enterText(
        find
            .descendant(of: dialogo, matching: find.byType(TextFormField))
            .at(0),
        _senhaValida,
      );
      await tester.enterText(
        find
            .descendant(of: dialogo, matching: find.byType(TextFormField))
            .at(1),
        _senhaValida,
      );
      await tester.tap(find.text('Redefinir'));
      await tester.pumpAndSettle();

      expect(repositorio.senhas, [_senhaValida]);
      expect(find.text('Senha redefinida'), findsOneWidget);
      expect(find.textContaining(_senhaValida), findsNothing);
    });

    testWidgets('erro na redefinição mostra o texto do código', (tester) async {
      final repositorio = _ProfessorFalso(
        erroSenha: const ApiException(codigo: 'PROFESSOR_NAO_ENCONTRADO'),
      );
      await _abrirEdicao(tester, repositorio);

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      final dialogo = find.byType(Form).last;
      await tester.enterText(
        find
            .descendant(of: dialogo, matching: find.byType(TextFormField))
            .at(0),
        _senhaValida,
      );
      await tester.enterText(
        find
            .descendant(of: dialogo, matching: find.byType(TextFormField))
            .at(1),
        _senhaValida,
      );
      await tester.tap(find.text('Redefinir'));
      await tester.pumpAndSettle();

      expect(find.text('Professor não encontrado.'), findsOneWidget);
      expect(find.text('Senha redefinida'), findsNothing);
    });
  });

  group('excluir', () {
    testWidgets('confirma no diálogo, envia DELETE e fecha com true', (
      tester,
    ) async {
      final repositorio = _ProfessorFalso();
      bool? resultado;
      await _abrirEdicao(tester, repositorio, aoFechar: (r) => resultado = r);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      await tester.tap(_acaoDoDialogo('Excluir'));
      await tester.pumpAndSettle();

      expect(repositorio.exclusoes, [3]);
      expect(resultado, isTrue);
    });

    testWidgets('recusa do servidor mostra o texto e não fecha', (
      tester,
    ) async {
      final repositorio = _ProfessorFalso(
        erroExcluir: const ApiException(codigo: 'REGISTRO_EM_USO'),
      );
      await _abrirEdicao(tester, repositorio);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      await tester.tap(_acaoDoDialogo('Excluir'));
      await tester.pumpAndSettle();

      expect(find.byType(EditarProfessorAdminScreen), findsOneWidget);
      expect(
        find.text('Este registro está em uso e não pode ser removido.'),
        findsOneWidget,
      );
    });
  });
}
