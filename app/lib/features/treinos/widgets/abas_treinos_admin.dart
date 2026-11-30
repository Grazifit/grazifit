import 'package:flutter/material.dart';

import '../../../core/design_system/tokens/cores_provisorias.dart';

/// Abas da área Treinos do Admin: Treinos livres, Exercícios e Personalizados.
///
/// É o desenho das abas que cada tela desenhava por conta própria, reunido
/// aqui para as três telas ficarem iguais. [atual] (0, 1 ou 2) é a aba da
/// tela: ela fica em destaque e não responde ao toque.
class AbasTreinosAdmin extends StatelessWidget {
  const AbasTreinosAdmin({
    super.key,
    required this.atual,
    this.onTreinosLivres,
    this.onExercicios,
    this.onPersonalizados,
  });

  final int atual;
  final VoidCallback? onTreinosLivres;
  final VoidCallback? onExercicios;
  final VoidCallback? onPersonalizados;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _Aba(
          rotulo: 'Treinos livres',
          selecionada: atual == 0,
          onTap: atual == 0 ? null : onTreinosLivres,
        ),
        _Aba(
          rotulo: 'Exercícios',
          selecionada: atual == 1,
          onTap: atual == 1 ? null : onExercicios,
        ),
        _Aba(
          rotulo: 'Personalizados',
          selecionada: atual == 2,
          onTap: atual == 2 ? null : onPersonalizados,
        ),
      ],
    );
  }
}

class _Aba extends StatelessWidget {
  const _Aba({
    required this.rotulo,
    required this.selecionada,
    required this.onTap,
  });

  final String rotulo;
  final bool selecionada;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selecionada ? corInstitucional : corSuperficieSuave,
      borderRadius: BorderRadius.circular(5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Text(
            rotulo,
            style: TextStyle(
              color: selecionada ? Colors.white : const Color(0xFF33413F),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
