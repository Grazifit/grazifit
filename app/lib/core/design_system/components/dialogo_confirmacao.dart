import 'package:flutter/material.dart';

/// Diálogo de confirmação no padrão de Patterns do Figma.
const _corScrimDialogo = Color(0x8C141A19);
const _corMarca = Color(0xFF02594F);
const corPerigoDialogo = Color(0xFFB3261E);
const larguraDialogo = 328.0;
const topoDialogo = 258.0;
const _estiloTituloDialogo = TextStyle(
  fontSize: 22,
  height: 28 / 22,
  fontWeight: FontWeight.w500,
  color: Color(0xFF28312F),
);
const _estiloTextoDialogo = TextStyle(
  fontSize: 16,
  height: 1.5,
  color: Color(0xFF3D4947),
);
const _estiloBotao = TextStyle(fontSize: 14, fontWeight: FontWeight.w500);

/// Chave da caixa branca do diálogo, para localizar em testes.
const chaveDialogoConfirmacao = ValueKey('dialogo-confirmacao');

/// Mostra scrim e caixa branca de 328, com 16 de margem e a 258 do topo,
/// com [titulo], [texto] opcional, "Voltar" e o botão [acao].
///
/// Com [destrutivo], a ação fica vermelha e o foco inicial vai para Voltar.
/// Devolve `true` só ao confirmar; Voltar ou toque fora devolvem `false`.
Future<bool> mostrarDialogoConfirmacao(
  BuildContext context, {
  required String titulo,
  String? texto,
  required String acao,
  bool destrutivo = false,
}) async {
  final confirmou = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fechar',
    barrierColor: _corScrimDialogo,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      final teclado = MediaQuery.viewInsetsOf(dialogContext).bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: teclado),
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, topoDialogo, 16, 0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: larguraDialogo),
              child: DecoratedBox(
                key: chaveDialogoConfirmacao,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1A141A19),
                      offset: Offset(0, 8),
                      blurRadius: 12,
                    ),
                    BoxShadow(
                      color: Color(0x1F141A19),
                      offset: Offset(0, 4),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(titulo, style: _estiloTituloDialogo),
                        if (texto != null) ...[
                          const SizedBox(height: 16),
                          Text(texto, style: _estiloTextoDialogo),
                        ],
                        const SizedBox(height: 16),
                        _BotoesDialogo(
                          acao: acao,
                          destrutivo: destrutivo,
                          onVoltar: () =>
                              Navigator.of(dialogContext).pop(false),
                          onConfirmar: () =>
                              Navigator.of(dialogContext).pop(true),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(animation),
          child: child,
        ),
      );
    },
  );
  return confirmou ?? false;
}

class _BotoesDialogo extends StatelessWidget {
  const _BotoesDialogo({
    required this.acao,
    required this.onVoltar,
    required this.onConfirmar,
    this.destrutivo = false,
  });

  final String acao;
  final VoidCallback onVoltar;
  final VoidCallback onConfirmar;
  final bool destrutivo;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: 8,
        runSpacing: 8,
        children: [
          TextButton(
            autofocus: destrutivo,
            onPressed: onVoltar,
            style: TextButton.styleFrom(
              foregroundColor: _corMarca,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              textStyle: _estiloBotao,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: onConfirmar,
            style: FilledButton.styleFrom(
              backgroundColor: destrutivo ? corPerigoDialogo : _corMarca,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              textStyle: _estiloBotao,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(acao),
          ),
        ],
      ),
    );
  }
}
