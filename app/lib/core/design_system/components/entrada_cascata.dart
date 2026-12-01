// app/lib/core/design_system/components/entrada_cascata.dart
//
// Entrada em cascata dos cards: cada item aparece com fade e
// um leve deslocamento vertical, um pouco depois do anterior.
//
// Uso:
//
//   EntradaCascata(
//     chave: dia, // muda quando chegam dados novos (dia, busca, filtro)
//     child: ListView(children: [
//       for (var i = 0; i < itens.length; i++)
//         ItemCascata(indice: i, child: Cartao(itens[i])),
//     ]),
//   )
//
// Regras:
// - toca quando o grupo aparece pela 1ª vez e quando [EntradaCascata.chave]
//   muda; não repete ao voltar para uma aba já visitada (as abas ficam montadas
//   em `NavegacaoAbas`, então o estado do grupo é mantido);
// - se a chave muda com a cascata ainda em andamento, ela segue até o fim sem
//   reiniciar (reiniciar apagaria por um quadro os itens já visíveis);
// - um único relógio para o grupo: itens montados depois (rolagem) já entram
//   prontos e não "piscam" de novo;
// - atraso de [Movimento.atrasoCascata] entre itens, só nos
//   [Movimento.limiteCascata] primeiros; os demais entram junto com o último
//   da cascata;
// - com "reduzir animações" ligado, tudo aparece direto.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../tokens/movimento.dart';

/// Tempo total da cascata: do 1º item começar até o último terminar.
Duration get duracaoTotalCascata =>
    Movimento.atrasoCascata * (Movimento.limiteCascata - 1) +
    Movimento.entradaItem;

/// Grupo de itens que entram em cascata. Envolve a lista inteira.
class EntradaCascata extends StatefulWidget {
  const EntradaCascata({super.key, this.chave, required this.child});

  /// Identifica os dados exibidos. Quando muda, a cascata toca de novo.
  final Object? chave;
  final Widget child;

  @override
  State<EntradaCascata> createState() => _EntradaCascataState();
}

class _EntradaCascataState extends State<EntradaCascata>
    with SingleTickerProviderStateMixin {
  late final AnimationController _relogio = AnimationController(
    vsync: this,
    duration: duracaoTotalCascata,
  );
  bool _iniciado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_iniciado) {
      _iniciado = true;
      _tocar();
    } else if (animacoesDesligadas(context) && _relogio.isAnimating) {
      // O usuário ligou "reduzir animações" no meio da cascata.
      _relogio.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant EntradaCascata oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Com a cascata ainda em andamento, os dados novos entram nela mesma:
    // reiniciar do zero apagaria por um quadro os itens já visíveis (ex.:
    // busca a cada tecla). Só toca de novo quando a anterior terminou.
    if (oldWidget.chave != widget.chave && !_relogio.isAnimating) _tocar();
  }

  void _tocar() {
    if (animacoesDesligadas(context)) {
      _relogio.value = 1;
    } else {
      _relogio.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _relogio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _EscopoCascata(relogio: _relogio, child: widget.child);
  }
}

class _EscopoCascata extends InheritedWidget {
  const _EscopoCascata({required this.relogio, required super.child});

  final Animation<double> relogio;

  @override
  bool updateShouldNotify(_EscopoCascata oldWidget) =>
      relogio != oldWidget.relogio;
}

/// Um item da cascata. Fora de uma [EntradaCascata], mostra o filho direto.
class ItemCascata extends StatelessWidget {
  const ItemCascata({super.key, required this.indice, required this.child});

  /// Posição do item na lista (0 = primeiro).
  final int indice;
  final Widget child;

  /// Intervalo (0..1 do relógio do grupo) em que o item [indice] entra.
  static Interval intervalo(int indice) {
    final total = duracaoTotalCascata.inMicroseconds;
    final posicao = math.min(math.max(indice, 0), Movimento.limiteCascata - 1);
    final inicio = (Movimento.atrasoCascata * posicao).inMicroseconds / total;
    final fim = inicio + Movimento.entradaItem.inMicroseconds / total;
    return Interval(inicio, math.min(fim, 1), curve: Movimento.curva);
  }

  @override
  Widget build(BuildContext context) {
    final escopo = context.dependOnInheritedWidgetOfExactType<_EscopoCascata>();
    if (escopo == null) return child;
    final progresso = escopo.relogio.drive(
      CurveTween(curve: intervalo(indice)),
    );
    // Mesma estrutura do início ao fim: o filho nunca é remontado.
    return FadeTransition(
      opacity: progresso,
      child: AnimatedBuilder(
        animation: progresso,
        child: child,
        builder: (context, filho) => Transform.translate(
          offset: Offset(
            0,
            (1 - progresso.value) * Movimento.deslocamentoCascata,
          ),
          child: filho,
        ),
      ),
    );
  }
}
