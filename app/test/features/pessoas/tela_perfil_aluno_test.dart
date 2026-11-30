import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/features/pessoas/data/perfil_aluno.dart';
import 'package:grazifit_app/features/pessoas/data/perfil_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/tela_perfil_aluno.dart';

const _perfil = PerfilAluno(
  nome: 'Ana Beatriz Ramos',
  desde: '12/03/2025',
  email: 'ana.ramos@exemplo.com',
  telefone: '11987650200',
  cpf: '98700001260',
  nascimento: '01/01/1965',
);

class _RepositorioFalso implements PerfilRepository {
  _RepositorioFalso([this._perfilFalso = _perfil]);

  final PerfilAluno _perfilFalso;

  @override
  Future<PerfilAluno> buscarPerfil() async => _perfilFalso;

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
  }) async {}

  @override
  Future<void> sair() async {}
}

void main() {
  testWidgets('mostra telefone e CPF com máscara', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: TelaPerfilAluno(repository: _RepositorioFalso())),
    );
    await tester.pumpAndSettle();

    expect(find.text('(11) 98765-0200'), findsOneWidget);
    expect(find.text('987.000.012-60'), findsOneWidget);
    expect(find.text('11987650200'), findsNothing);
    expect(find.text('98700001260'), findsNothing);
    expect(find.text('01/01/1965'), findsOneWidget);
  });

  testWidgets('cabeçalho mostra Aluno(a) desde a data de cadastro', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: TelaPerfilAluno(repository: _RepositorioFalso())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aluno(a) desde 12/03/2025'), findsOneWidget);
  });

  testWidgets('cabeçalho mostra só Aluna sem data de cadastro', (tester) async {
    const semData = PerfilAluno(
      nome: 'Ana Beatriz Ramos',
      desde: '',
      email: 'ana.ramos@exemplo.com',
      telefone: '11987650200',
      cpf: '98700001260',
      nascimento: '01/01/1965',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: TelaPerfilAluno(repository: _RepositorioFalso(semData)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aluno(a)'), findsOneWidget);
    expect(find.textContaining('desde'), findsNothing);
  });
}
