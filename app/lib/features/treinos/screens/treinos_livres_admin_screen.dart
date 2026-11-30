import 'package:flutter/material.dart';

import '../../../core/design_system/components/paginacao_numerada.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../state/treinos_livres_admin_state.dart';
import '../widgets/abas_treinos_admin.dart';

/// Lista de treinos livres disponíveis aos alunos, na área do Admin.
/// Os dados e a navegação são fornecidos pela composição/integracão futura.
class TreinosLivresAdminScreen extends StatelessWidget {
  const TreinosLivresAdminScreen({
    super.key,
    this.estado = EstadoTreinosLivresAdmin.vazio,
    this.treinos = const [],
    this.onAbrirTreino,
    this.onAbrirExercicios,
    this.onAbrirPersonalizados,
    this.onNovoTreino,
    this.onTentarNovamente,
    this.onNavegar,
    this.mostrarNavegacaoInferior = true,
  });

  final bool mostrarNavegacaoInferior;
  final EstadoTreinosLivresAdmin estado;
  final List<TreinoLivreAdminItem> treinos;
  final ValueChanged<TreinoLivreAdminItem>? onAbrirTreino;
  final VoidCallback? onAbrirExercicios;
  final VoidCallback? onAbrirPersonalizados;

  /// Quando informado, mostra o botão "Novo treino".
  final VoidCallback? onNovoTreino;
  final VoidCallback? onTentarNovamente;
  final ValueChanged<int>? onNavegar;

  @override
  Widget build(BuildContext context) {
    return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Scaffold(
            floatingActionButton: onNovoTreino == null
                ? null
                : FloatingActionButton.extended(
                    // Tag própria: a casca do Admin já tem outro botão flutuante
                    // (Pessoas) e a tag padrão repetida quebra a animação de rota.
                    heroTag: 'novo-treino-livre',
                    onPressed: onNovoTreino,
                    backgroundColor: corInstitucional,
                    foregroundColor: Colors.white,
                    icon: const Icon(Icons.add),
                    label: const Text('Novo treino'),
                  ),
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        16,
                        16,
                        onNovoTreino == null ? 20 : 88,
                      ),
                      children: [
                        const Text(
                          'Treinos',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF26312F),
                          ),
                        ),
                        const SizedBox(height: 16),
                        AbasTreinosAdmin(
                          atual: 0,
                          onExercicios: () => _abrirExercicios(context),
                          onPersonalizados: () => _abrirPersonalizados(context),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Disponíveis para todos os alunos',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF78827F),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _conteudo(context),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: mostrarNavegacaoInferior
                ? _NavegacaoAdmin(
                    onSelecionar: (indice) => _navegar(context, indice),
                  )
                : null,
          ),
        ),
      );
  }

  Widget _conteudo(BuildContext context) {
    switch (estado) {
      case EstadoTreinosLivresAdmin.carregando:
        return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator(color: corInstitucional)),
        );
      case EstadoTreinosLivresAdmin.erro:
      case EstadoTreinosLivresAdmin.semConexao:
        final offline = estado == EstadoTreinosLivresAdmin.semConexao;
        return _EstadoTreinos(
          icone: offline ? Icons.cloud_off_outlined : Icons.error_outline,
          mensagem: offline
              ? 'Sem conexão. Confira sua internet e tente novamente.'
              : 'Não foi possível carregar os treinos livres.',
          onTentarNovamente: onTentarNovamente,
        );
      case EstadoTreinosLivresAdmin.vazio:
      case EstadoTreinosLivresAdmin.dados:
        if (treinos.isEmpty) return const _ListaVazia();
        return _ListaTreinosPaginada(
          treinos: treinos,
          onSelecionar: onAbrirTreino,
        );
    }
  }

  void _abrirPersonalizados(BuildContext context) {
    final callback = onAbrirPersonalizados;
    if (callback != null) {
      callback();
      return;
    }
    _avisar(context, 'Treinos personalizados aguardando integração.');
  }

  void _abrirExercicios(BuildContext context) {
    final callback = onAbrirExercicios;
    if (callback != null) {
      callback();
      return;
    }
    _avisar(context, 'Biblioteca de exercícios aguardando integração.');
  }

  void _navegar(BuildContext context, int indice) {
    if (indice == 3) return;
    final callback = onNavegar;
    if (callback != null) {
      callback(indice);
      return;
    }
    const destinos = ['Início', 'Pessoas', 'Aulas'];
    _avisar(context, 'A área ${destinos[indice]} aguarda integração.');
  }

  void _avisar(BuildContext context, String mensagem) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensagem)));
  }
}

/// Mostra uma página por vez (TreinoLivreAdminItem) e a paginação embaixo. Volta à página 1
/// quando a lista recebida muda (recarga depois de criar, editar ou excluir).
class _ListaTreinosPaginada extends StatefulWidget {
  const _ListaTreinosPaginada({required this.treinos, required this.onSelecionar});

  final List<TreinoLivreAdminItem> treinos;
  final ValueChanged<TreinoLivreAdminItem>? onSelecionar;

  @override
  State<_ListaTreinosPaginada> createState() => _ListaTreinosPaginadaState();
}

class _ListaTreinosPaginadaState extends State<_ListaTreinosPaginada> {
  int _pagina = 1;

  @override
  void didUpdateWidget(_ListaTreinosPaginada antigo) {
    super.didUpdateWidget(antigo);
    if (!identical(antigo.treinos, widget.treinos)) _pagina = 1;
  }

  @override
  Widget build(BuildContext context) {
    final total = totalDePaginas(widget.treinos.length);
    return Column(
      children: [
        _ListaTreinos(
          treinos: itensDaPagina(widget.treinos, _pagina),
          onSelecionar: widget.onSelecionar,
        ),
        if (total > 1) ...[
          const SizedBox(height: 16),
          PaginacaoNumerada(
            pagina: _pagina.clamp(1, total),
            totalPaginas: total,
            onMudarPagina: (p) => setState(() => _pagina = p),
          ),
        ],
      ],
    );
  }
}

class _ListaTreinos extends StatelessWidget {
  const _ListaTreinos({required this.treinos, required this.onSelecionar});

  final List<TreinoLivreAdminItem> treinos;
  final ValueChanged<TreinoLivreAdminItem>? onSelecionar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: Column(
        children: [
          for (var indice = 0; indice < treinos.length; indice++) ...[
            if (indice > 0) const Divider(height: 1, color: corDivisor),
            InkWell(
              onTap: onSelecionar == null
                  ? null
                  : () => onSelecionar!(treinos[indice]),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        treinos[indice].nome,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF26312F),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: corSuperficieSuave,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        treinos[indice].tipoExibicao,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF46514F),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ListaVazia extends StatelessWidget {
  const _ListaVazia();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      color: Colors.white,
      child: const Text(
        'Nenhum treino livre disponível no momento.',
        style: TextStyle(fontSize: 13, color: Color(0xFF78827F)),
      ),
    );
  }
}

class _EstadoTreinos extends StatelessWidget {
  const _EstadoTreinos({
    required this.icone,
    required this.mensagem,
    this.onTentarNovamente,
  });

  final IconData icone;
  final String mensagem;
  final VoidCallback? onTentarNovamente;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(icone, size: 32, color: corInstitucional),
          const SizedBox(height: 12),
          Text(mensagem, textAlign: TextAlign.center),
          if (onTentarNovamente != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onTentarNovamente,
              child: const Text('Tentar novamente'),
            ),
          ],
        ],
      ),
    );
  }
}

class _NavegacaoAdmin extends StatelessWidget {
  const _NavegacaoAdmin({required this.onSelecionar});

  final ValueChanged<int> onSelecionar;

  static const _itens = [
    (Icons.home_outlined, 'Início'),
    (Icons.people_outline, 'Pessoas'),
    (Icons.directions_run, 'Aulas'),
    (Icons.fitness_center, 'Treinos'),
  ];

  @override
  Widget build(BuildContext context) {
    return Material(
      color: corInstitucional,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var indice = 0; indice < _itens.length; indice++)
                Expanded(
                  child: InkWell(
                    onTap: () => onSelecionar(indice),
                    child: Column(
                      children: [
                        Container(
                          width: 28,
                          height: 3,
                          color: indice == 3 ? Colors.white : Colors.transparent,
                        ),
                        const SizedBox(height: 7),
                        Icon(
                          _itens[indice].$1,
                          size: 22,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _itens[indice].$2,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
