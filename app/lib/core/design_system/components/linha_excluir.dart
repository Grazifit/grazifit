// app/lib/core/design_system/components/linha_excluir.dart

import 'package:flutter/material.dart';

import '../tokens/cores_provisorias.dart';

/// Linha de ação destrutiva no fim de um formulário de edição, no mesmo
/// desenho da linha "Excluir aluno" do cadastro de aluno: rótulo à esquerda
/// e a ação em vermelho à direita, entre divisórias.
class LinhaExcluir extends StatelessWidget {
  const LinhaExcluir({
    super.key,
    required this.rotulo,
    required this.carregando,
    required this.onPressed,
    this.acao = 'Excluir',
  });

  final String rotulo;
  final String acao;
  final bool carregando;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    const borda = BorderSide(color: corDivisor);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      decoration: const BoxDecoration(border: Border(top: borda, bottom: borda)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            rotulo,
            style: const TextStyle(fontSize: 15, color: Colors.black87),
          ),
          TextButton(
            onPressed: onPressed,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: carregando
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    acao,
                    style: const TextStyle(
                      color: corErro,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
