import 'package:flutter/material.dart';

import '../tokens/movimento.dart';

/// Duração das animações das abas (zero com "reduzir animações").
Duration duracaoAnimacaoAbas(BuildContext context) =>
    duracaoAnimacao(context, Movimento.padrao);

class BarraAbasAnimada extends StatelessWidget {
  const BarraAbasAnimada({
    super.key,
    required this.indiceAtual,
    required this.destinos,
    required this.onSelecionar,
    required this.cor,
  });

  final int indiceAtual;
  final List<(IconData, String)> destinos;
  final ValueChanged<int> onSelecionar;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final duracao = duracaoAnimacaoAbas(context);
    const respiroVertical = 4.0;
    final altura = (84 - MediaQuery.of(context).viewPadding.bottom)
        .clamp(60.0, 84.0)
        .toDouble();
    return Container(
      color: cor,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: altura,
          child: Center(
            child: Stack(
              children: [
                Row(
                  children: [
                    for (var i = 0; i < destinos.length; i++)
                      Expanded(
                        child: Semantics(
                          selected: indiceAtual == i,
                          child: InkWell(
                            onTap: () => onSelecionar(i),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: respiroVertical,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(height: 8),
                                  Icon(
                                    destinos[i].$1,
                                    size: 22,
                                    color: indiceAtual == i
                                        ? Colors.white
                                        : Colors.white70,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    destinos[i].$2,
                                    style: TextStyle(
                                      color: indiceAtual == i
                                          ? Colors.white
                                          : Colors.white70,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Positioned(
                  top: respiroVertical,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: AnimatedAlign(
                      duration: duracao,
                      curve: Curves.easeInOut,
                      alignment: AlignmentDirectional(
                        2 * indiceAtual / (destinos.length - 1) - 1,
                        0,
                      ),
                      child: FractionallySizedBox(
                        widthFactor: 1 / destinos.length,
                        child: Center(
                          child: Container(
                            width: 28,
                            height: 3,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
