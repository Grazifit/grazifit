import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/features/pessoas/data/professor_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/cadastro_professor_screen.dart';

/// Repositório falso: guarda as senhas que chegaram ao envio.
class _ProfessorFalso implements ProfessorRepository {
  final senhasRecebidas = <String>[];

  @override
  Future<Professor> criar({
    required String nome,
    required String cpf,
    required String email,
    required String senha,
    required String telefone,
    Map<String, dynamic>? endereco,
  }) async {
    senhasRecebidas.add(senha);
    return const Professor(
      idProfessor: 1,
      nome: 'Marina Alves',
      email: 'marina@exemplo.com',
      telefone: '45999990000',
      status: true,
    );
  }

  @override
  Future<Professor> buscar(int idProfessor) => throw UnimplementedError();

  @override
  Future<Professor> atualizar(
    int idProfessor, {
    required String nome,
    required String telefone,
    String? email,
    Map<String, dynamic>? endereco,
  }) => throw UnimplementedError();

  @override
  Future<void> alterarStatus(int idProfessor, {required bool ativo}) =>
      throw UnimplementedError();

  @override
  Future<void> redefinirSenha(int idProfessor, String senha) =>
      throw UnimplementedError();

  @override
  Future<void> excluir(int idProfessor) => throw UnimplementedError();
}

/// Campo de texto logo abaixo do rótulo [rotulo].
Finder _campo(String rotulo) => find.descendant(
  of: find.ancestor(of: find.text(rotulo), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);

Future<_ProfessorFalso> _abrir(WidgetTester tester) async {
  tester.view.physicalSize = const Size(430, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repositorio = _ProfessorFalso();
  Repositorios.professores = repositorio;
  await tester.pumpWidget(
    const ProviderScope(
      child: MaterialApp(home: CadastroProfessorScreen()),
    ),
  );
  return repositorio;
}

Future<void> _preencher(WidgetTester tester, String senha) async {
  await tester.enterText(_campo('Nome completo'), 'Marina Alves');
  await tester.enterText(_campo('CPF'), '52998224725');
  await tester.enterText(_campo('E-mail'), 'marina@exemplo.com');
  await tester.enterText(_campo('Senha'), senha);
  await tester.enterText(_campo('Telefone'), '45999990000');
}

Future<void> _salvar(WidgetTester tester) async {
  await tester.tap(find.text('Salvar cadastro'));
  await tester.pumpAndSettle();
}

void main() {
  group('cadastro de professor: regra de senha', () {
    const recusadas = [
      (
        'sem letra maiúscula',
        'senhaboa1#',
        'Senha deve ter ao menos 1 letra maiúscula.',
      ),
      (
        'sem caractere especial',
        'Senhaboa12',
        'Senha deve ter ao menos 1 caractere especial.',
      ),
      ('7 caracteres', 'Senha#1', 'Senha deve ter de 8 a 12 caracteres.'),
      (
        '13 caracteres',
        'Senhaboa123#x',
        'Senha deve ter de 8 a 12 caracteres.',
      ),
    ];

    for (final caso in recusadas) {
      testWidgets('bloqueia envio com ${caso.$1}', (tester) async {
        final repositorio = await _abrir(tester);
        await _preencher(tester, caso.$2);

        await _salvar(tester);

        expect(find.text(caso.$3), findsOneWidget);
        expect(repositorio.senhasRecebidas, isEmpty);
      });
    }

    testWidgets('envia senha valida', (tester) async {
      final repositorio = await _abrir(tester);
      await _preencher(tester, 'Senhaboa1#');

      await _salvar(tester);

      expect(repositorio.senhasRecebidas, ['Senhaboa1#']);
    });
  });
}
