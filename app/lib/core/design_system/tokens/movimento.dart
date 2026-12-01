// app/lib/core/design_system/tokens/movimento.dart
//
// Tokens de movimento do app: durações, curvas e limites da
// cascata ficam aqui para o design ajustar num lugar só.
//
// Regras:
// - cada animação dura de 200 a 350 ms e não usa curva de "quicar";
// - a cascata tem atraso de no máximo 50 ms entre itens e só nos 8 primeiros;
// - com "reduzir animações" ligado no aparelho, toda duração vira zero.

import 'package:flutter/widgets.dart';

class Movimento {
  Movimento._();

  /// Feedback de toque (escala ao pressionar).
  static const toque = Duration(milliseconds: 200);

  /// Animações curtas de interface (abas, barra inferior).
  static const padrao = Duration(milliseconds: 250);

  /// Entrada de cada item da cascata.
  static const entradaItem = Duration(milliseconds: 300);

  /// Transição entre telas (push/pop).
  static const transicaoTela = Duration(milliseconds: 300);

  /// Atraso entre um item e o próximo na cascata.
  static const atrasoCascata = Duration(milliseconds: 40);

  /// Quantos itens entram um a um; os demais entram junto com o último.
  static const limiteCascata = 8;

  /// Deslocamento vertical inicial da cascata, em pixels.
  static const deslocamentoCascata = 12.0;

  /// Escala do card enquanto pressionado.
  static const escalaPressionado = 0.97;

  /// Curva padrão: desacelera no fim, sem bounce/elastic.
  static const curva = Curves.easeOutCubic;
}

/// `true` quando o aparelho pede para reduzir/remover animações.
bool animacoesDesligadas(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Devolve [normal], ou zero quando o aparelho pede para reduzir animações.
///
/// Use em toda animação do app (padrão de `duracaoAnimacaoAbas`).
Duration duracaoAnimacao(
  BuildContext context, [
  Duration normal = Movimento.padrao,
]) => animacoesDesligadas(context) ? Duration.zero : normal;
