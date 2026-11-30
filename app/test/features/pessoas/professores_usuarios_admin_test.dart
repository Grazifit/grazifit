import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/inicio/data/admin_repository.dart';
import 'package:grazifit_app/features/inicio/screens/paginas_admin.dart';
import 'package:grazifit_app/features/pessoas/data/usuarios_admin_data.dart';
import 'package:grazifit_app/features/pessoas/screens/cadastro_professor_screen.dart';
import 'package:grazifit_app/features/pessoas/screens/editar_professor_admin_screen.dart';

/// Anota cada consulta (lista, página, ativos) e simula o servidor.
class _AdminFalso implements AdminRepository {
  _AdminFalso({this.alunosAtivos = 3, this.professoresInativos = 4});

  final int alunosAtivos;
  final int professoresAtivos = 25;
  final int professoresInativos;
  final consultas = <(String, int, bool?)>[];
  Object? falha;

  List<UsuarioAdminData> _pagina(
    String prefixo,
    int pagina,
    int total,
    bool ativo,
  ) {
    final inicio = (pagina - 1) * tamanhoPaginaUsuariosAdmin;
    var fim = inicio + tamanhoPaginaUsuariosAdmin;
    if (fim > total) fim = total;
    return [
      for (var i = inicio; i < fim; i++)
        UsuarioAdminData(
          id: i + 1,
          nome: '$prefixo ${i + 1}',
          ativo: ativo,
          complemento: '',
        ),
    ];
  }

  @override
  Future<UsuariosAdminData> buscarUsuarios({
    int pagina = 1,
    bool? ativo,
  }) async {
    consultas.add(('alunos', pagina, ativo));
    final total = ativo == false ? 0 : alunosAtivos;
    return UsuariosAdminData(
      alunos: _pagina('Aluno', pagina, total, ativo ?? true),
      professores: const [],
      total: total,
    );
  }

  @override
  Future<UsuariosAdminData> buscarProfessores({
    int pagina = 1,
    bool? ativo,
  }) async {
    consultas.add(('professores', pagina, ativo));
    final erro = falha;
    if (erro != null) throw erro;
    final total = ativo == false ? professoresInativos : professoresAtivos;
    return UsuariosAdminData(
      alunos: const [],
      professores: _pagina('Professor', pagina, total, ativo ?? true),
      total: total,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_AdminFalso> _abrir(WidgetTester tester, [_AdminFalso? admin]) async {
  tester.view.physicalSize = const Size(430, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final falso = admin ?? _AdminFalso();
  Repositorios.admin = falso;
  await tester.pumpWidget(
    const ProviderScope(child: MaterialApp(home: PaginaUsuariosAdmin())),
  );
  await tester.pumpAndSettle();
  return falso;
}

Future<void> _tocar(WidgetTester tester, String texto) async {
  await tester.tap(find.text(texto));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('abrir a tela busca só a lista de alunos', (tester) async {
    final admin = await _abrir(tester);

    expect(admin.consultas, [('alunos', 1, true)]);
  });

  testWidgets('aba Professores lista 10 professores ativos do servidor', (
    tester,
  ) async {
    final admin = await _abrir(tester);

    await _tocar(tester, 'Professores');

    expect(admin.consultas.last, ('professores', 1, true));
    expect(admin.consultas.where((c) => c.$1 == 'professores'), hasLength(1));
    expect(find.text('Professor 1'), findsOneWidget);
    expect(find.text('Professor 10'), findsOneWidget);
    expect(find.text('Professor 11'), findsNothing);
    expect(find.text('Aluno 1'), findsNothing);
  });

  testWidgets('linha do professor mostra nome e situação', (tester) async {
    await _abrir(tester);
    await _tocar(tester, 'Professores');

    final linha = find
        .ancestor(of: find.text('Professor 1'), matching: find.byType(InkWell))
        .first;
    expect(
      find.descendant(of: linha, matching: find.text('Ativo')),
      findsOneWidget,
    );
  });

  testWidgets('filtro Inativos pede status inativo e volta à página 1', (
    tester,
  ) async {
    final admin = await _abrir(tester, _AdminFalso(professoresInativos: 25));
    await _tocar(tester, 'Professores');
    await _tocar(tester, '2');
    expect(admin.consultas.last, ('professores', 2, true));

    await _tocar(tester, 'Inativos');

    expect(admin.consultas.last, ('professores', 1, false));
    expect(find.text('Professor 1'), findsOneWidget);
  });

  testWidgets('paginação usa o total do servidor e pede a página escolhida', (
    tester,
  ) async {
    final admin = await _abrir(tester);
    await _tocar(tester, 'Professores');

    expect(find.byTooltip('Próxima página'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.byTooltip('Próxima página'));
    await tester.pumpAndSettle();

    expect(admin.consultas.last, ('professores', 2, true));
    expect(find.text('Professor 11'), findsOneWidget);
    expect(find.text('Professor 1'), findsNothing);
  });

  testWidgets('com 10 ou menos professores, não mostra paginação', (
    tester,
  ) async {
    await _abrir(tester);
    await _tocar(tester, 'Professores');
    await _tocar(tester, 'Inativos');

    expect(find.text('Professor 4'), findsOneWidget);
    expect(find.byTooltip('Próxima página'), findsNothing);
  });

  testWidgets('busca por nome filtra a página atual de professores', (
    tester,
  ) async {
    final admin = await _abrir(tester);
    await _tocar(tester, 'Professores');
    final consultasAntes = admin.consultas.length;

    await tester.enterText(find.byType(TextField), 'professor 10');
    await tester.pumpAndSettle();

    expect(find.text('Professor 10'), findsOneWidget);
    expect(find.text('Professor 1'), findsNothing);
    expect(admin.consultas, hasLength(consultasAntes));

    await tester.enterText(find.byType(TextField), 'professor 11');
    await tester.pumpAndSettle();
    expect(find.text('Nenhum usuário encontrado.'), findsOneWidget);
  });

  testWidgets('trocar de aba volta à página 1 e mantém o filtro', (
    tester,
  ) async {
    final admin = await _abrir(tester, _AdminFalso(alunosAtivos: 25));
    await _tocar(tester, '2');
    expect(admin.consultas.last, ('alunos', 2, true));

    await _tocar(tester, 'Professores');
    expect(admin.consultas.last, ('professores', 1, true));

    await _tocar(tester, '2');
    await _tocar(tester, 'Inativos');
    await _tocar(tester, 'Alunos');

    expect(admin.consultas.last, ('alunos', 1, false));
    expect(find.text('Nenhum aluno inativo.'), findsOneWidget);
  });

  testWidgets('erro ao buscar professores mostra Tentar novamente', (
    tester,
  ) async {
    final admin = _AdminFalso()..falha = const ApiException(statusCode: 500);
    await _abrir(tester, admin);
    await _tocar(tester, 'Professores');

    expect(find.text('Não foi possível carregar os usuários.'), findsOneWidget);

    admin.falha = null;
    await _tocar(tester, 'Tentar novamente');

    expect(admin.consultas.last, ('professores', 1, true));
    expect(find.text('Professor 1'), findsOneWidget);
  });

  testWidgets('sem conexão ao buscar professores mostra o aviso de rede', (
    tester,
  ) async {
    final admin = _AdminFalso()..falha = const ApiException();
    await _abrir(tester, admin);
    await _tocar(tester, 'Professores');

    expect(
      find.text('Sem conexão. Confira sua internet e tente novamente.'),
      findsOneWidget,
    );
    expect(find.text('Tentar novamente'), findsOneWidget);
  });

  testWidgets('voltar do cadastro de professor recarrega a aba na página 1', (
    tester,
  ) async {
    final admin = await _abrir(tester);
    await _tocar(tester, 'Professores');
    await _tocar(tester, '2');
    expect(admin.consultas.last, ('professores', 2, true));

    await _tocar(tester, 'Novo professor');
    expect(find.byType(CadastroProfessorScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(CadastroProfessorScreen))).pop();
    await tester.pumpAndSettle();

    expect(admin.consultas.last, ('professores', 1, true));
    expect(find.text('Professor 1'), findsOneWidget);
  });

  testWidgets('tocar num professor abre a edição, não o resumo', (
    tester,
  ) async {
    await _abrir(tester);
    await _tocar(tester, 'Professores');

    await _tocar(tester, 'Professor 1');

    expect(find.byType(EditarProfessorAdminScreen), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
  });
}
