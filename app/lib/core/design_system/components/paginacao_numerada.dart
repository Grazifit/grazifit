import 'package:flutter/material.dart';

/// Itens por página nas listas do Admin que paginam no próprio app.
const int itensPorPagina = 10;

/// Quantas páginas [total] itens ocupam (no mínimo 1).
int totalDePaginas(int total, {int porPagina = itensPorPagina}) =>
    total <= 0 ? 1 : (total / porPagina).ceil();

/// Fatia de [itens] que pertence a [pagina] (começa em 1). Uma página fora do
/// intervalo é ajustada ao limite, para a lista nunca ficar vazia por engano.
List<T> itensDaPagina<T>(
  List<T> itens,
  int pagina, {
  int porPagina = itensPorPagina,
}) {
  final ultima = totalDePaginas(itens.length, porPagina: porPagina);
  final atual = pagina.clamp(1, ultima);
  final inicio = (atual - 1) * porPagina;
  final fim = inicio + porPagina > itens.length
      ? itens.length
      : inicio + porPagina;
  return itens.sublist(inicio, fim);
}

const _verde = Color(0xFF005B50);
const _texto = Color(0xFF33413F);

/// Setas e números de página, no mesmo visual da lista de alunos. Mostra até
/// cinco números em volta da atual e some quando há uma página só.
class PaginacaoNumerada extends StatelessWidget {
  const PaginacaoNumerada({
    super.key,
    required this.pagina,
    required this.totalPaginas,
    required this.onMudarPagina,
  });

  final int pagina;
  final int totalPaginas;
  final ValueChanged<int> onMudarPagina;

  @override
  Widget build(BuildContext context) {
    if (totalPaginas <= 1) return const SizedBox.shrink();

    var primeira = pagina - 2;
    if (primeira + 4 > totalPaginas) primeira = totalPaginas - 4;
    if (primeira < 1) primeira = 1;
    final ultima = primeira + 4 > totalPaginas ? totalPaginas : primeira + 4;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Página anterior',
          onPressed: pagina <= 1 ? null : () => onMudarPagina(pagina - 1),
          icon: const Icon(Icons.chevron_left, color: _verde),
        ),
        for (var numero = primeira; numero <= ultima; numero++) ...[
          if (numero > primeira) const SizedBox(width: 4),
          _BotaoPagina(
            numero: numero,
            selecionada: numero == pagina,
            onTap: numero == pagina ? null : () => onMudarPagina(numero),
          ),
        ],
        IconButton(
          tooltip: 'Próxima página',
          onPressed: pagina >= totalPaginas
              ? null
              : () => onMudarPagina(pagina + 1),
          icon: const Icon(Icons.chevron_right, color: _verde),
        ),
      ],
    );
  }
}

class _BotaoPagina extends StatelessWidget {
  const _BotaoPagina({
    required this.numero,
    required this.selecionada,
    required this.onTap,
  });

  final int numero;
  final bool selecionada;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selecionada,
      label: 'Página $numero',
      child: Material(
        color: selecionada ? _verde : const Color(0xFFEFF3F2),
        borderRadius: BorderRadius.circular(5),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(5),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: Text(
                '$numero',
                style: TextStyle(
                  color: selecionada ? Colors.white : _texto,
                  fontSize: 12,
                  fontWeight: selecionada ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
