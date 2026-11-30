import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/features/pessoas/data/professor_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/perfil_professor_screen.dart';
import 'package:grazifit_app/features/pessoas/state/perfil_professor_providers.dart';

const _professor = Professor(
  idProfessor: 1,
  nome: 'Carla Nunes',
  email: 'carla@exemplo.com',
  telefone: '11987650200',
  status: true,
  cpf: '98700001260',
);

void main() {
  testWidgets('mostra telefone e CPF do professor com máscara', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          perfilProfessorProvider.overrideWith((ref) async => _professor),
        ],
        child: const MaterialApp(home: PerfilProfessorScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('(11) 98765-0200'), findsOneWidget);
    expect(find.text('987.000.012-60'), findsOneWidget);
    expect(find.text('11987650200'), findsNothing);
    expect(find.text('98700001260'), findsNothing);
  });
}
