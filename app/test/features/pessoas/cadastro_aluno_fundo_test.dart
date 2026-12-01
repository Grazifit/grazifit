// Cadastro e edição de aluno (mesma tela) com o mesmo fundo
// claro do cadastro de professor, no lugar do cinza semitransparente.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/features/pessoas/data/aluno_cadastro.dart';
import 'package:grazifit_app/features/pessoas/data/aluno_repository.dart';
import 'package:grazifit_app/features/pessoas/data/professor_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/criar_cadastro_aluno.dart';
import 'package:grazifit_app/features/pessoas/screens/editar_professor_admin_screen.dart';

import '../../helpers/animacoes.dart';

class _AlunoPendente extends AlunoRepository {
  _AlunoPendente() : super(ApiClient());

  @override
  Future<AlunoCadastro> buscar(int idAluno) =>
      Completer<AlunoCadastro>().future;
}

class _ProfessorPendente extends ProfessorRepository {
  _ProfessorPendente() : super(ApiClient());

  @override
  Future<Professor> buscar(int idProfessor) => Completer<Professor>().future;
}

Color? _fundo(WidgetTester tester, Type tela) => tester
    .widget<Scaffold>(
      find
          .descendant(of: find.byType(tela), matching: find.byType(Scaffold))
          .first,
    )
    .backgroundColor;

Future<void> _abrir(WidgetTester tester, Widget tela) => tester.pumpWidget(
  ProviderScope(
    overrides: [
      alunoRepositoryProvider.overrideWithValue(_AlunoPendente()),
      professorRepositoryProvider.overrideWithValue(_ProfessorPendente()),
    ],
    child: appDeTeste(tela, semAnimacoes: true),
  ),
);

void main() {
  testWidgets('cadastro de aluno usa o fundo do cadastro de professor', (
    tester,
  ) async {
    await _abrir(tester, const EditarProfessorAdminScreen(idProfessor: 1));
    final fundoProfessor = _fundo(tester, EditarProfessorAdminScreen);
    expect(fundoProfessor, const Color(0xFFF3F4F6));

    await _abrir(tester, const CriarCadastroAlunoScreen(criacao: true));
    expect(_fundo(tester, CriarCadastroAlunoScreen), fundoProfessor);
    expect(
      _fundo(tester, CriarCadastroAlunoScreen),
      isNot(const Color(0xD3D3D3D3)),
    );
  });

  testWidgets('edição de aluno (mesma tela) também usa o fundo claro', (
    tester,
  ) async {
    await _abrir(tester, const CriarCadastroAlunoScreen(idAluno: 1));
    await tester.pump();

    expect(_fundo(tester, CriarCadastroAlunoScreen), const Color(0xFFF3F4F6));
  });
}
