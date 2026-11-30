import 'package:flutter/material.dart';

import '../../../core/design_system/components/campo_busca_lista.dart';
import '../../../core/design_system/components/chip_filtro_selecionavel.dart';
import '../../../core/design_system/components/paginacao_numerada.dart';

/// Tipos de treino oferecidos como filtro, na ordem exibida: (valor, rótulo).
const tiposDeTreinoFiltro = <(String, String)>[
  ('forca', 'Força'),
  ('hipertrofia', 'Hipertrofia'),
  ('resistencia', 'Resistência'),
  ('cardio', 'Cardio'),
  ('mobilidade', 'Mobilidade'),
];

/// Busca por nome, filtro por tipo e paginação de 10 itens, para as listas de
/// treinos do Admin (livres e personalizados).
///
/// Tudo opera sobre [itens], já carregados: buscar, filtrar ou trocar de página
/// não faz nova requisição. O resultado é calculado só quando a busca, o filtro
/// ou a lista mudam, e qualquer mudança volta à página 1.
class ListaTreinosFiltravel<T> extends StatefulWidget {
  const ListaTreinosFiltravel({
    super.key,
    required this.itens,
    required this.nomeDe,
    required this.tipoDe,
    required this.construirLista,
    this.hintBusca = 'Buscar treino',
  });

  final List<T> itens;
  final String Function(T item) nomeDe;
  final String Function(T item) tipoDe;

  /// Desenha as linhas da página atual.
  final Widget Function(List<T> daPagina) construirLista;
  final String hintBusca;

  @override
  State<ListaTreinosFiltravel<T>> createState() =>
      _ListaTreinosFiltravelState<T>();
}

class _ListaTreinosFiltravelState<T> extends State<ListaTreinosFiltravel<T>> {
  final _busca = TextEditingController();
  final _tipos = <String>{};
  List<T> _filtrados = const [];
  int _pagina = 1;

  @override
  void initState() {
    super.initState();
    _refiltrar();
  }

  @override
  void didUpdateWidget(ListaTreinosFiltravel<T> antigo) {
    super.didUpdateWidget(antigo);
    if (!identical(antigo.itens, widget.itens)) _refiltrar();
  }

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  /// Recalcula [_filtrados] e volta à página 1. Chamar dentro de `setState`
  /// (ou no `initState`/`didUpdateWidget`).
  void _refiltrar() {
    _pagina = 1;
    final consulta = _busca.text.trim().toLowerCase();
    _filtrados = widget.itens.where((item) {
      final nomeOk =
          consulta.isEmpty || widget.nomeDe(item).toLowerCase().contains(consulta);
      final tipoOk = _tipos.isEmpty || _tipos.contains(widget.tipoDe(item));
      return nomeOk && tipoOk;
    }).toList();
  }

  void _alternarTipo(String tipo) {
    setState(() {
      if (!_tipos.add(tipo)) _tipos.remove(tipo);
      _refiltrar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalPaginas = totalDePaginas(_filtrados.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CampoBuscaLista(
          controller: _busca,
          hint: widget.hintBusca,
          onChanged: (_) => setState(_refiltrar),
          onLimpar: () {
            _busca.clear();
            setState(_refiltrar);
          },
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (valor, rotulo) in tiposDeTreinoFiltro)
              ChipFiltroSelecionavel(
                rotulo: rotulo,
                selecionado: _tipos.contains(valor),
                onTap: () => _alternarTipo(valor),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (_filtrados.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            child: const Text(
              'Nenhum treino encontrado para os filtros selecionados.',
              style: TextStyle(fontSize: 13, color: Color(0xFF78827F)),
            ),
          )
        else ...[
          widget.construirLista(itensDaPagina(_filtrados, _pagina)),
          if (totalPaginas > 1) ...[
            const SizedBox(height: 16),
            PaginacaoNumerada(
              pagina: _pagina.clamp(1, totalPaginas),
              totalPaginas: totalPaginas,
              onMudarPagina: (p) => setState(() => _pagina = p),
            ),
          ],
        ],
      ],
    );
  }
}
