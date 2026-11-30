import 'package:flutter/material.dart';

import '../design_system/components/barra_abas_animada.dart';

/// Mantém as abas já visitadas montadas e anima o conteúdo e a seleção.
class NavegacaoAbas extends StatefulWidget {
  const NavegacaoAbas({
    super.key,
    required this.indiceAtual,
    required this.totalAbas,
    required this.pagina,
    required this.barraInferior,
    this.sobreposicao,
  });

  final int indiceAtual;
  final int totalAbas;
  final Widget Function(int indice) pagina;
  final Widget barraInferior;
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
    final duracao = duracaoAnimacaoAbas(context);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          for (var indice = 0; indice < widget.totalAbas; indice++)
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
      bottomNavigationBar: widget.barraInferior,
    );
  }
}
