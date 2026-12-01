// app/lib/core/design_system/components/esqueleto_cards.dart
//
// Skeleton genérico de carregamento: alguns blocos com forma
// de card de lista. É o padrão do `EstadoAsync`; telas com layout próprio
// passam um skeleton específico pelo parâmetro `esqueleto` do `EstadoAsync`.

import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../tokens/movimento.dart';

/// Cor base dos ossos do skeleton (cinza claro, sem token de marca).
const _corOsso = Color(0xFFEBEBF4);

/// Efeito do skeleton: brilho contínuo, ou cor fixa (sem animação) quando o
/// aparelho pede para reduzir animações.
PaintingEffect efeitoEsqueleto(BuildContext context) =>
    animacoesDesligadas(context)
    ? const SolidColorEffect(color: _corOsso)
    : const ShimmerEffect(baseColor: _corOsso);

/// Envolve um layout de skeleton com o efeito padrão do app.
///
/// Só os [Bone] dentro de [child] são pintados como osso; o resto (fundo branco
/// dos cards, espaçamentos) aparece como está.
class Esqueleto extends StatelessWidget {
  const Esqueleto({super.key, required this.child, this.rotulo});

  final Widget child;

  /// Texto lido pelo leitor de tela. Padrão: 'Carregando...'.
  final String? rotulo;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: rotulo ?? 'Carregando...',
      liveRegion: true,
      child: ExcludeSemantics(
        // Sem toque e sem foco de teclado: os botões montados com dados
        // fictícios não podem ser acionados durante o carregamento.
        child: ExcludeFocus(
          child: IgnorePointer(
            child: Skeletonizer.zone(
              effect: efeitoEsqueleto(context),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton genérico: [quantidade] cards de lista empilhados.
class EsqueletoCards extends StatelessWidget {
  const EsqueletoCards({
    super.key,
    this.quantidade = 5,
    this.rotulo,
    this.recuoLateral = true,
  });

  final int quantidade;
  final String? rotulo;

  /// Recuo de 16 px nas laterais. Use `false` quando o pai já tem o recuo,
  /// para o skeleton ficar com a mesma largura dos cards reais.
  final bool recuoLateral;

  @override
  Widget build(BuildContext context) {
    return Esqueleto(
      rotulo: rotulo,
      // Rolagem travada: funciona com altura limitada (corta o excesso) ou
      // livre (ocupa só o necessário).
      child: SingleChildScrollView(
        primary: false,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          recuoLateral ? 16 : 0,
          4,
          recuoLateral ? 16 : 0,
          24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < quantidade; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              const EsqueletoCard(),
            ],
          ],
        ),
      ),
    );
  }
}

/// Um card do skeleton: título, linha de apoio e linha curta.
class EsqueletoCard extends StatelessWidget {
  const EsqueletoCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Bone(width: 140, height: 18, uniRadius: 4),
          SizedBox(height: 12),
          Bone(width: 200, height: 12, uniRadius: 4),
          SizedBox(height: 8),
          Bone(width: 96, height: 12, uniRadius: 4),
        ],
      ),
    );
  }
}
