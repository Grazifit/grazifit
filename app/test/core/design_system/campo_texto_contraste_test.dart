// Campo de texto legível sobre o fundo cinza claro das telas de formulário
// (0xFFF3F4F6) e sobre o branco: texto de ajuda com contraste de pelo menos
// 4,5:1 (texto pequeno, WCAG AA) e borda do campo com pelo menos 1,5:1.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/campo_texto.dart';

const _fundoClaro = Color(0xFFF3F4F6);

/// Razão de contraste da WCAG 2.x entre duas cores opacas.
double contraste(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (claro, escuro) = la > lb ? (la, lb) : (lb, la);
  return (claro + 0.05) / (escuro + 0.05);
}

void main() {
  testWidgets('texto de ajuda e borda com contraste suficiente', (
    tester,
  ) async {
    final controle = TextEditingController();
    addTearDown(controle.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: _fundoClaro,
          body: CampoTexto(
            label: 'Peso',
            controller: controle,
            helper: 'Em quilos',
          ),
        ),
      ),
    );

    final ajuda = tester.widget<Text>(find.text('Em quilos')).style!.color!;
    expect(contraste(ajuda, _fundoClaro), greaterThanOrEqualTo(4.5));
    expect(contraste(ajuda, Colors.white), greaterThanOrEqualTo(4.5));

    final decoracao = tester
        .widget<TextField>(find.byType(TextField))
        .decoration!;
    final borda = decoracao.enabledBorder! as OutlineInputBorder;
    expect(borda.borderSide.style, BorderStyle.solid);
    expect(borda.borderSide.width, greaterThan(0));
    // A borda separa o campo branco do fundo e do próprio branco.
    expect(
      contraste(borda.borderSide.color, _fundoClaro),
      greaterThanOrEqualTo(1.5),
    );
    expect(
      contraste(borda.borderSide.color, Colors.white),
      greaterThanOrEqualTo(1.5),
    );
    expect(decoracao.border!.borderSide.color, borda.borderSide.color);
    // Foco e erro continuam com as cores próprias.
    expect(
      (decoracao.focusedBorder! as OutlineInputBorder).borderSide.width,
      1.5,
    );
  });

  test('referência: o cinza antigo (grey 600) ficava abaixo de 4,5:1', () {
    expect(contraste(Colors.grey.shade600, _fundoClaro), lessThan(4.5));
    expect(contraste(Colors.white, _fundoClaro), lessThan(1.5));
  });
}
