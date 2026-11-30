import 'package:flutter/material.dart';

/// Ícone da modalidade pelo código da categoria. Usado pela agenda, pelo
/// detalhe da aula e por Meus agendamentos. Código desconhecido cai em halteres.
IconData iconeDaModalidade(String codigo) {
  switch (codigo) {
    case 'musculacao':
      return Icons.fitness_center;
    case 'funcional':
      return Icons.sports_gymnastics;
    case 'pilates':
      return Icons.self_improvement;
    case 'crossfit':
      return Icons.sports_martial_arts;
    case 'danca':
      return Icons.music_note;
    case 'spinning':
      return Icons.directions_bike;
    default:
      return Icons.fitness_center;
  }
}
