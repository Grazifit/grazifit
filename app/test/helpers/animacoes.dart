// Helpers de teste para animações.
//
// O skeleton tem brilho contínuo: um `pumpAndSettle` com o skeleton na tela
// nunca termina. Use [appDeTeste] com `semAnimacoes: true` (ou envolva a tela
// em [SemAnimacoes]) para simular "reduzir animações" do aparelho: todas as
// animações do app ficam com duração zero e o skeleton fica parado.

import 'package:flutter/material.dart';

/// Liga "reduzir animações" ([MediaQueryData.disableAnimations]) na subárvore.
class SemAnimacoes extends StatelessWidget {
  const SemAnimacoes({super.key, required this.child, this.ligado = true});

  final Widget child;
  final bool ligado;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: ligado),
    child: child,
  );
}

/// MaterialApp mínimo para testes de componentes. Com [semAnimacoes], vale
/// também para as rotas empilhadas (o MediaQuery envolve o Navigator).
Widget appDeTeste(Widget home, {bool semAnimacoes = false, ThemeData? tema}) =>
    MaterialApp(
      theme: tema,
      builder: (context, child) =>
          SemAnimacoes(ligado: semAnimacoes, child: child!),
      home: home,
    );
