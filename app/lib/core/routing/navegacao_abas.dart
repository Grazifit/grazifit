import 'package:flutter/material.dart';

/// Mantém as abas já visitadas montadas e anima o conteúdo e a seleção.
class NavegacaoAbas extends StatefulWidget {
  const NavegacaoAbas({
    super.key,
    required this.indiceAtual,
    required this.destinos,
    required this.pagina,
    required this.onSelecionar,
    required this.corBarra,
    this.sobreposicao,
  });

  final int indiceAtual;
  final List<(IconData, String)> destinos;
  final Widget Function(int indice) pagina;
  final ValueChanged<int> onSelecionar;
  final Color corBarra;
  final Widget? sobreposicao;

  @override
  State<NavegacaoAbas> createState() => _NavegacaoAbasState();
}

class _NavegacaoAbasState extends State<NavegacaoAbas> {
  late final _abasVisitadas = <int>{widget.indiceAtual};

  @override
  void didUpdateWidget(covariant NavegacaoAbas oldWidget) {
    super.didUpdateWidget(oldWidget);
    _abasVisitadas.add(widget.indiceAtual);
  }

  @override
  Widget build(BuildContext context) {
    final duracao = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 250);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          for (var indice = 0; indice < widget.destinos.length; indice++)
            AnimatedOpacity(
              duration: duracao,
              curve: Curves.easeInOut,
              opacity: indice == widget.indiceAtual ? 1 : 0,
              child: _abasVisitadas.contains(indice)
                  ? IgnorePointer(
                      ignoring: indice != widget.indiceAtual,
                      child: ExcludeSemantics(
                        excluding: indice != widget.indiceAtual,
                        child: ExcludeFocus(
                          excluding: indice != widget.indiceAtual,
                          child: TickerMode(
                            enabled: indice == widget.indiceAtual,
                            child: widget.pagina(indice),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ?widget.sobreposicao,
        ],
      ),
      bottomNavigationBar: _barraNavegacao(duracao),
    );
  }

  Widget _barraNavegacao(Duration duracao) {
    const respiroVertical = 4.0;
    final destinos = widget.destinos;
    final altura = (84 - MediaQuery.of(context).viewPadding.bottom)
        .clamp(60.0, 84.0)
        .toDouble();
    return Container(
      color: widget.corBarra,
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
                          selected: widget.indiceAtual == i,
                          child: InkWell(
                            onTap: () => widget.onSelecionar(i),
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
                                    color: widget.indiceAtual == i
                                        ? Colors.white
                                        : Colors.white70,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    destinos[i].$2,
                                    style: TextStyle(
                                      color: widget.indiceAtual == i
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
                        2 * widget.indiceAtual / (destinos.length - 1) - 1,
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
