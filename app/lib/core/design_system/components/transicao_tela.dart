// app/lib/core/design_system/components/transicao_tela.dart
//
// Transição única entre telas: a tela nova desliza um pouco
// da direita e aparece com fade. Registrada uma vez só no tema do
// `MaterialApp.router` (`main.dart`), vale para todo `push` e rota do
// go_router que use página Material.

import 'package:flutter/material.dart';

import '../tokens/movimento.dart';

class TransicaoDeslizarFade extends PageTransitionsBuilder {
  const TransicaoDeslizarFade();

  /// Fração da largura da tela que a página percorre ao entrar.
  static const deslocamento = 0.08;

  static final _deslizar = Tween<Offset>(
    begin: const Offset(deslocamento, 0),
    end: Offset.zero,
  ).chain(CurveTween(curve: Movimento.curva));

  static final _fade = CurveTween(curve: Movimento.curva);

  @override
  Duration get transitionDuration => Movimento.transicaoTela;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Reduzir animações: a tela aparece direto, sem movimento, e some
    // na hora ao voltar (a rota ainda leva [transitionDuration] para fechar,
    // porque a duração não depende do `context`).
    if (animacoesDesligadas(context)) {
      return _SemTransicao(animation: animation, child: child);
    }
    return SlideTransition(
      position: animation.drive(_deslizar),
      child: FadeTransition(opacity: animation.drive(_fade), child: child),
    );
  }
}

/// Mostra a tela parada e a esconde assim que ela começa a sair (pop), sem
/// remontar o filho: a tela de baixo aparece no mesmo quadro.
class _SemTransicao extends AnimatedWidget {
  const _SemTransicao({
    required Animation<double> animation,
    required this.child,
  }) : super(listenable: animation);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final status = (listenable as Animation<double>).status;
    final saindo =
        status == AnimationStatus.reverse ||
        status == AnimationStatus.dismissed;
    return Visibility(visible: !saindo, maintainState: true, child: child);
  }
}

/// Tema de transição do app: a mesma [TransicaoDeslizarFade] em toda
/// plataforma.
const temaTransicaoTelas = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: TransicaoDeslizarFade(),
    TargetPlatform.iOS: TransicaoDeslizarFade(),
    TargetPlatform.fuchsia: TransicaoDeslizarFade(),
    TargetPlatform.linux: TransicaoDeslizarFade(),
    TargetPlatform.macOS: TransicaoDeslizarFade(),
    TargetPlatform.windows: TransicaoDeslizarFade(),
  },
);
