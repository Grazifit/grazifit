// app/lib/core/design_system/components/escala_toque.dart
//
// Feedback de toque dos cards clicáveis: o card encolhe um
// pouco enquanto está pressionado e volta ao soltar. O ripple do InkWell
// continua. Cards sem ação ([ativo] = false) não animam.
//
// Uso (o InkWell avisa quando o destaque de toque liga/desliga, o que já
// cancela a escala se o dedo virar rolagem):
//
//   EscalaToque(
//     ativo: onTap != null,
//     builder: (context, aoPressionar) => InkWell(
//       onTap: onTap,
//       onHighlightChanged: aoPressionar,
//       child: ...,
//     ),
//   )

import 'package:flutter/widgets.dart';

import '../tokens/movimento.dart';

class EscalaToque extends StatefulWidget {
  const EscalaToque({super.key, required this.ativo, required this.builder});

  /// Se o card tem ação de toque. Sem ação, nada anima.
  final bool ativo;

  /// Monta o card; ligue `aoPressionar` no `onHighlightChanged` do InkWell.
  final Widget Function(BuildContext context, ValueChanged<bool>? aoPressionar)
  builder;

  @override
  State<EscalaToque> createState() => _EscalaToqueState();
}

class _EscalaToqueState extends State<EscalaToque> {
  bool _pressionado = false;

  void _aoPressionar(bool valor) {
    if (valor != _pressionado && mounted) {
      setState(() => _pressionado = valor);
    }
  }

  @override
  void didUpdateWidget(covariant EscalaToque oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.ativo) _pressionado = false;
  }

  @override
  Widget build(BuildContext context) {
    final filho = widget.builder(context, widget.ativo ? _aoPressionar : null);
    // Estrutura fixa (o filho não é remontado se o card ganhar/perder ação);
    // sem ação, a escala fica sempre em 1.
    return AnimatedScale(
      scale: widget.ativo && _pressionado ? Movimento.escalaPressionado : 1,
      duration: duracaoAnimacao(context, Movimento.toque),
      curve: Movimento.curva,
      child: filho,
    );
  }
}
