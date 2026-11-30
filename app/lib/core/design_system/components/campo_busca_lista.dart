import 'package:flutter/material.dart';

import '../tokens/cores_provisorias.dart';

/// Campo de busca das listas do Admin (borda fina, botão de limpar). É o
/// mesmo da biblioteca de exercícios.
class CampoBuscaLista extends StatelessWidget {
  const CampoBuscaLista({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onLimpar,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onLimpar;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF8A9492), fontSize: 14),
        prefixIcon: const Icon(Icons.search, color: corInstitucional),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Limpar busca',
                icon: const Icon(Icons.close),
                onPressed: onLimpar,
              ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: Color(0xFFBECBC8)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: Color(0xFFBECBC8)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: corInstitucional),
        ),
      ),
    );
  }
}
