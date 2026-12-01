// O app real (`GraziFitApp`, main.dart) registra a transição global de telas
// no tema. Se o `theme` sair do `MaterialApp.router`, falha.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/transicao_tela.dart';
import 'package:grazifit_app/features/auth/screens/login_screen.dart';
import 'package:grazifit_app/main.dart';

void main() {
  testWidgets('o app usa a TransicaoDeslizarFade em todas as plataformas', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: GraziFitApp()));
    await tester.pump();

    // Tela inicial sem sessão: o login, dentro do MaterialApp.router do app.
    final contexto = tester.element(find.byType(LoginScreen));
    final tema = Theme.of(contexto).pageTransitionsTheme;
    for (final plataforma in TargetPlatform.values) {
      expect(tema.builders[plataforma], isA<TransicaoDeslizarFade>());
    }

    // E a rota empilhada pelo app usa de fato essa transição.
    Navigator.of(contexto)
        .push(MaterialPageRoute<void>(builder: (_) => const Text('tela nova')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.ancestor(
        of: find.text('tela nova'),
        matching: find.byType(SlideTransition),
      ),
      findsWidgets,
    );
    await tester.pumpAndSettle();
  });
}
