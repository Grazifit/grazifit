// app/lib/core/design_system/components/barra_navegacao_admin.dart

import 'package:flutter/material.dart';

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
  Widget build(BuildContext context) {
    final altura = (84 - MediaQuery.of(context).viewPadding.bottom)
        .clamp(60.0, 84.0)
        .toDouble();
    return Container(
      color: cor,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: altura,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var i = 0; i < destinos.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onSelecionar(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 28,
                          height: 3,
                          margin: const EdgeInsets.only(bottom: 5),
                          decoration: BoxDecoration(
                            color: destinoAtual == i
                                ? Colors.white
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        Icon(
                          destinos[i].$1,
                          size: 22,
                          color: destinoAtual == i
                              ? Colors.white
                              : Colors.white70,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          destinos[i].$2,
                          style: TextStyle(
                            color: destinoAtual == i
                                ? Colors.white
                                : Colors.white70,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
