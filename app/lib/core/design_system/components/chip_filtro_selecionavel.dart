import 'package:flutter/material.dart';

import '../tokens/cores_provisorias.dart';

/// Chip de filtro que liga e desliga (verde quando marcado). Usado nas listas
/// do Admin com filtro por dificuldade ou por tipo.
class ChipFiltroSelecionavel extends StatelessWidget {
  const ChipFiltroSelecionavel({
    super.key,
    required this.rotulo,
    required this.selecionado,
    required this.onTap,
  });

  final String rotulo;
  final bool selecionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selecionado ? corInstitucional : corSuperficieSuave,
      borderRadius: BorderRadius.circular(5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Text(
            rotulo,
            style: TextStyle(
              color: selecionado ? Colors.white : const Color(0xFF33413F),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
