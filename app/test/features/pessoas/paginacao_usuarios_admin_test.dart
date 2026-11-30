import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/features/inicio/screens/paginas_admin.dart';
import 'package:grazifit_app/features/pessoas/data/aluno_cadastro.dart';
import 'package:grazifit_app/features/pessoas/data/aluno_repository.dart';
import 'package:grazifit_app/features/pessoas/data/usuarios_admin_data.dart';
import 'package:grazifit_app/features/pessoas/screens/criar_cadastro_aluno.dart';
import 'package:grazifit_app/features/pessoas/screens/tela_usuarios_admin.dart';
import 'package:shared/dtos/aluno_criacao_dto.dart';

/// Recebe as mesmas consultas que o repositório faria: página e situação.
UsuariosAdminData _resposta({
  required int pagina,
  required bool ativos,
  required int totalDoFiltro,
}) {
  final inicio = (pagina - 1) * tamanhoPaginaUsuariosAdmin;
  var fim = inicio + tamanhoPaginaUsuariosAdmin;
  if (fim > totalDoFiltro) fim = totalDoFiltro;
  return UsuariosAdminData(
    alunos: [
      for (var i = inicio; i < fim; i++)
        UsuarioAdminData(id: i + 1, nome: 'Aluno ${i + 1}', ativo: ativos),
    ],
    professores: const [],
    total: totalDoFiltro,
  );
}

/// Anota cada consulta feita à lista (página, ativos) e devolve o total do
/// filtro pedido.
Future<void> _abrirPagina(
  WidgetTester tester, {
  required List<(int, bool)> consultas,
  int totalAtivos = 25,
  int totalInativos = 4,
}) async {
  tester.view.physicalSize = const Size(430, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        usuariosAdminProvider.overrideWith((ref) async {
          final ativos =
              ref.watch(filtroUsuariosAdminProvider) ==
              FiltroUsuariosAdmin.ativos;
          final pagina = ref.watch(paginaUsuariosAdminProvider);
          consultas.add((pagina, ativos));
          return _resposta(
            pagina: pagina,
            ativos: ativos,
            totalDoFiltro: ativos ? totalAtivos : totalInativos,
          );
        }),
        alunoRepositoryProvider.overrideWithValue(_RepositorioFalso()),
      ],
      child: const MaterialApp(home: PaginaUsuariosAdmin()),
    ),
  );
  await tester.pumpAndSettle();
}

class _RepositorioFalso implements AlunoRepository {
  @override
  Future<AlunoCadastro> buscar(int idAluno) async => AlunoCadastro(
    id: idAluno,
    nome: 'Aluno $idAluno',
    email: 'aluno$idAluno@exemplo.com',
    telefone: '45999990000',
    ativo: true,
    cpf: '52998224725',
    dataNascimento: '1995-03-20',
    endereco: null,
  );

  @override
  Future<int> criar(AlunoCriacaoDto aluno) async => 99;

  // Métodos de ação não são usados nestes testes.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('paginação numerada (CA-16, CA-17, CA-19)', () {
    testWidgets('mostra no máximo 10 alunos e a paginação com a página 1', (
      tester,
    ) async {
      final consultas = <(int, bool)>[];
      await _abrirPagina(tester, consultas: consultas);

      expect(find.text('Aluno 1'), findsOneWidget);
      expect(find.text('Aluno 10'), findsOneWidget);
      expect(find.text('Aluno 11'), findsNothing);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(consultas.last, (1, true));
    });

    testWidgets('trocar de página pede a página seguinte ao servidor', (
      tester,
    ) async {
      final consultas = <(int, bool)>[];
      await _abrirPagina(tester, consultas: consultas);

      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();

      expect(consultas.last, (2, true));
      expect(find.text('Aluno 11'), findsOneWidget);
      expect(find.text('Aluno 1'), findsNothing);
    });

    testWidgets('setas anterior e próxima mudam a página', (tester) async {
      final consultas = <(int, bool)>[];
      await _abrirPagina(tester, consultas: consultas);

      await tester.tap(find.byTooltip('Próxima página'));
      await tester.pumpAndSettle();
      expect(consultas.last, (2, true));

      await tester.tap(find.byTooltip('Página anterior'));
      await tester.pumpAndSettle();
      expect(consultas.last, (1, true));
    });

    testWidgets('na primeira página, a seta anterior fica desabilitada', (
      tester,
    ) async {
      await _abrirPagina(tester, consultas: []);

      final anterior = tester.widget<IconButton>(
        find.ancestor(
          of: find.byTooltip('Página anterior'),
          matching: find.byType(IconButton),
        ),
      );
      expect(anterior.onPressed, isNull);
    });

    testWidgets('com 10 ou menos alunos no total, não mostra paginação', (
      tester,
    ) async {
      await _abrirPagina(tester, consultas: [], totalAtivos: 10);

      expect(find.text('Aluno 10'), findsOneWidget);
      expect(find.byTooltip('Próxima página'), findsNothing);
      expect(find.text('2'), findsNothing);
    });

    testWidgets('lista vazia não mostra paginação nem página vazia', (
      tester,
    ) async {
      await _abrirPagina(tester, consultas: [], totalAtivos: 0);

      expect(find.byTooltip('Próxima página'), findsNothing);
      expect(find.text('Nenhum aluno ativo.'), findsOneWidget);
    });

    testWidgets('com 7 páginas, mostra 5 números em volta da atual', (
      tester,
    ) async {
      await _abrirPagina(tester, consultas: [], totalAtivos: 70);

      expect(find.text('5'), findsOneWidget);
      expect(find.text('6'), findsNothing);
    });
  });

  group('filtro Ativos e Inativos vai ao servidor (CA-18, CA-22)', () {
    testWidgets('escolher Inativos pede status inativo e volta à página 1', (
      tester,
    ) async {
      final consultas = <(int, bool)>[];
      await _abrirPagina(tester, consultas: consultas, totalInativos: 25);

      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(consultas.last, (2, true));

      await tester.tap(find.text('Inativos'));
      await tester.pumpAndSettle();

      expect(consultas.last, (1, false));
      expect(find.text('Aluno 1'), findsOneWidget);
    });

    testWidgets('total e paginação refletem só o filtro escolhido', (
      tester,
    ) async {
      await _abrirPagina(
        tester,
        consultas: [],
        totalAtivos: 25,
        totalInativos: 4,
      );

      expect(find.byTooltip('Próxima página'), findsOneWidget);

      await tester.tap(find.text('Inativos'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Próxima página'), findsNothing);
      expect(find.text('Aluno 1'), findsOneWidget);
      expect(find.text('Aluno 4'), findsOneWidget);
      expect(find.text('Aluno 5'), findsNothing);
    });

    testWidgets('voltar do cadastro mantém o filtro e a página vai para 1', (
      tester,
    ) async {
      final consultas = <(int, bool)>[];
      await _abrirPagina(tester, consultas: consultas, totalInativos: 25);

      await tester.tap(find.text('Inativos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(consultas.last, (2, false));

      await tester.tap(find.text('Aluno 11'));
      await tester.pumpAndSettle();
      expect(find.byType(CriarCadastroAlunoScreen), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(consultas.last, (1, false));
      expect(find.text('Aluno 1'), findsOneWidget);
    });
  });
}
