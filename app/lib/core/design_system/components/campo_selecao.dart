// app/lib/core/design_system/components/campo_selecao.dart

import 'package:flutter/material.dart';

/// Campo que abre uma lista para escolher um valor (ex.: aluno, professor).
///
/// Mesmo desenho do [CampoTexto]: rótulo acima, caixa branca sem borda, raio
/// 8, e a mensagem de erro em vermelho abaixo. [valor] nulo mostra [hint].
class CampoSelecao extends StatelessWidget {
  const CampoSelecao({
    super.key,
    required this.label,
    required this.valor,
    required this.onTap,
    this.hint = 'Selecionar',
    this.erro,
    this.helper,
  });

  final String label;
  final String? valor;
  final VoidCallback? onTap;
  final String hint;

  /// Mensagem de validação; quando informada, a caixa ganha a borda vermelha.
  final String? erro;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final temErro = erro != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: temErro
                    ? Border.all(color: Colors.redAccent)
                    : null,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      valor ?? hint,
                      style: TextStyle(
                        fontSize: 15,
                        color: valor == null
                            ? Colors.grey.shade400
                            : Colors.black87,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: Colors.grey.shade600),
                ],
              ),
            ),
          ),
        ),
        if (temErro) ...[
          const SizedBox(height: 6),
          Text(
            erro!,
            style: const TextStyle(fontSize: 12, color: Colors.redAccent),
          ),
        ] else if (helper != null) ...[
          const SizedBox(height: 6),
          Text(
            helper!,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ],
    );
  }
}
