import 'package:flutter/material.dart';

/// Estilo único da data por extenso no cabeçalho das telas de aula/agenda.
const estiloDataCabecalho = TextStyle(
  fontSize: 15,
  fontWeight: FontWeight.w600,
  color: Colors.black87,
);

/// Data em uma linha, reduzida proporcionalmente se não couber na largura.
class TextoDataCabecalho extends StatelessWidget {
  const TextoDataCabecalho(this.texto, {super.key, this.centralizar = false});

  final String texto;
  final bool centralizar;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: centralizar ? Alignment.center : Alignment.centerLeft,
      child: Text(
        texto,
        maxLines: 1,
        textAlign: centralizar ? TextAlign.center : TextAlign.start,
        style: estiloDataCabecalho,
      ),
    );
  }
}
