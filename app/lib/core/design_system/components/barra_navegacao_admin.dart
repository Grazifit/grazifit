// app/lib/core/design_system/components/barra_navegacao_admin.dart

import 'package:flutter/material.dart';

import 'barra_abas_animada.dart';

/// Rodapé de navegação da área Admin (Início, Pessoas, Aulas e Treinos).
///
/// É o rodapé da casca do Admin (`AdminShellScreen`), extraído para ser
/// reaproveitado por telas abertas por cima dela e manter a mesma cor, altura
/// e indicador. [destinoAtual] é o índice marcado; [onSelecionar] recebe o
/// índice tocado (0 Início, 1 Pessoas, 2 Aulas, 3 Treinos).
class BarraNavegacaoAdmin extends StatelessWidget {
  const BarraNavegacaoAdmin({
    super.key,
    required this.destinoAtual,
    required this.onSelecionar,
  });

  final int destinoAtual;
  final ValueChanged<int> onSelecionar;

  static const destinos = [
    (Icons.home_outlined, 'Início'),
    (Icons.people_outline, 'Pessoas'),
    (Icons.directions_run, 'Aulas'),
    (Icons.fitness_center, 'Treinos'),
  ];

  static const Color cor = Color(0xFF005B50);

  @override
  Widget build(BuildContext context) => BarraAbasAnimada(
    indiceAtual: destinoAtual,
    destinos: destinos,
    onSelecionar: onSelecionar,
    cor: cor,
  );
}
