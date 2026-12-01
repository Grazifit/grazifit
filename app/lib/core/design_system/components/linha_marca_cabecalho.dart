// app/lib/core/design_system/components/linha_marca_cabecalho.dart
//
// Linha do topo das abas do professor: símbolo da marca centralizado e o
// botão Sair à direita. O título da tela fica numa linha própria, logo
// abaixo, em tamanho normal (sem precisar encolher para caber).

import 'package:flutter/material.dart';

import 'botao_sair.dart';

/// Símbolo da marca usado no topo das telas (o mesmo da agenda do aluno).
const logoMarcaCabecalho = 'lib/features/agendamentos/widgets/logo.png';

/// Linha com o símbolo da marca (32 x 32) no centro e o [BotaoSair] na
/// direita. O símbolo fica no centro da largura disponível, então os recuos
/// laterais do pai devem ser iguais para ele ficar no centro da tela.
class LinhaMarcaCabecalho extends StatelessWidget {
  const LinhaMarcaCabecalho({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            logoMarcaCabecalho,
            width: 32,
            height: 32,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
          const Align(alignment: Alignment.centerRight, child: BotaoSair()),
        ],
      ),
    );
  }
}
