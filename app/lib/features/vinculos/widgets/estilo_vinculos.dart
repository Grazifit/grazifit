import 'package:flutter/material.dart';

/// Verde da marca para hover, foco e toque (o tema padrão deixa roxo).
const corMarcaVinculos = Color(0xFF02594F);
const overlayMarcaVinculos = WidgetStatePropertyAll(Color(0x1402594F));
const splashMarcaVinculos = Color(0x1F02594F);

/// Botão de texto verde, com overlay verde.
final estiloBotaoTextoVinculos = TextButton.styleFrom(
  foregroundColor: corMarcaVinculos,
).copyWith(overlayColor: overlayMarcaVinculos);

/// Cor do trilho ligado: `_n300` de `aula_avulsa_admin_screen.dart`.
const corTrilhoLigadoVinculos = Color(0xFFC0CBC8);

/// Título da linha: `estiloRotulo` de `aula_avulsa_admin_screen.dart`.
const estiloRotuloVinculos = TextStyle(
  fontFamily: 'Barlow',
  fontSize: 14,
  fontWeight: FontWeight.w600,
);

/// Linha selecionável de uma lista (aluno ou professor a vincular).
/// Usa o mesmo SwitchListTile de "Nova aula avulsa". Seleção única é
/// controlada pela tela: tocar no selecionado limpa a seleção.
class LinhaSelecaoVinculo extends StatelessWidget {
  const LinhaSelecaoVinculo({
    super.key,
    required this.titulo,
    required this.selecionada,
    required this.onTap,
  });

  final String titulo;
  final bool selecionada;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // O cartão da lista não tem recuo lateral; o padding alinha a linha.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        activeThumbColor: corMarcaVinculos,
        activeTrackColor: corTrilhoLigadoVinculos,
        inactiveThumbColor: const Color(0xFF9E9E9E),
        inactiveTrackColor: const Color(0xFFE6E9E8),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        title: Text(titulo, style: estiloRotuloVinculos),
        value: selecionada,
        onChanged: onTap == null ? null : (_) => onTap!(),
      ),
    );
  }
}
