import 'package:flutter/material.dart';

import '../../../core/design_system/components/barra_navegacao_admin.dart';
import '../../../core/design_system/components/paginacao_numerada.dart';

import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../../treinos/widgets/abas_treinos_admin.dart';
import '../state/biblioteca_exercicios_admin_state.dart';

/// Biblioteca de exercícios da área Admin. Busca e filtros operam somente
/// sobre os itens recebidos pela integração.
class BibliotecaExerciciosAdminScreen extends StatefulWidget {
  const BibliotecaExerciciosAdminScreen({
    super.key,
    this.estado = EstadoBibliotecaExerciciosAdmin.vazio,
    this.exercicios = const [],
    this.onAbrirTreinosLivres,
    this.onAbrirPersonalizados,
    this.onSelecionarExercicio,
    this.onNovoExercicio,
    this.onTentarNovamente,
    this.onNavegar,
  });

  final EstadoBibliotecaExerciciosAdmin estado;
  final List<ExercicioBibliotecaAdminItem> exercicios;
  final VoidCallback? onAbrirTreinosLivres;
  final VoidCallback? onAbrirPersonalizados;
  final ValueChanged<ExercicioBibliotecaAdminItem>? onSelecionarExercicio;

  /// Botão "Novo exercício". Sem callback, o botão não aparece.
  final VoidCallback? onNovoExercicio;
  final VoidCallback? onTentarNovamente;
  final ValueChanged<int>? onNavegar;

  @override
  State<BibliotecaExerciciosAdminScreen> createState() =>
      _BibliotecaExerciciosAdminScreenState();
}

class _BibliotecaExerciciosAdminScreenState
    extends State<BibliotecaExerciciosAdminScreen> {
  final _buscaController = TextEditingController();
  final _dificuldadesSelecionadas = <String>{};

  // Resultado de busca + filtro, calculado só quando algo muda (não a cada
  // rebuild), e a página atual dele.
  List<ExercicioBibliotecaAdminItem> _filtrados = const [];
  int _pagina = 1;

  @override
  void initState() {
    super.initState();
    _refiltrar();
  }

  @override
  void didUpdateWidget(BibliotecaExerciciosAdminScreen antigo) {
    super.didUpdateWidget(antigo);
    if (!identical(antigo.exercicios, widget.exercicios)) {
      _refiltrar();
    }
  }

  @override
  void dispose() {
    _buscaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Scaffold(
            floatingActionButton: widget.onNovoExercicio == null
                ? null
                : FloatingActionButton.extended(
                    onPressed: widget.onNovoExercicio,
                    backgroundColor: corInstitucional,
                    foregroundColor: Colors.white,
                    icon: const Icon(Icons.add),
                    label: const Text('Novo exercício'),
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
                        widget.onNovoExercicio == null ? 20 : 88,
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
                          atual: 1,
                          onTreinosLivres: _abrirTreinosLivres,
                          onPersonalizados: _abrirPersonalizados,
                        ),
                        const SizedBox(height: 16),
                        _campoBusca(),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _FiltroDificuldade(
                              rotulo: 'Iniciante',
                              selecionado: _dificuldadesSelecionadas
                                  .contains('iniciante'),
                              onTap: () => _alternarDificuldade('iniciante'),
                            ),
                            _FiltroDificuldade(
                              rotulo: 'Intermediário',
                              selecionado: _dificuldadesSelecionadas
                                  .contains('intermediario'),
                              onTap: () => _alternarDificuldade('intermediario'),
                            ),
                            _FiltroDificuldade(
                              rotulo: 'Avançado',
                              selecionado: _dificuldadesSelecionadas
                                  .contains('avancado'),
                              onTap: () => _alternarDificuldade('avancado'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _conteudo(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: BarraNavegacaoAdmin(
              destinoAtual: 3,
              onSelecionar: _navegar,
            ),
          ),
        ),
      );
  }

  Widget _campoBusca() {
    return TextField(
      controller: _buscaController,
      onChanged: (_) => setState(_refiltrar),
      decoration: InputDecoration(
        hintText: 'Buscar exercício',
        hintStyle: const TextStyle(color: Color(0xFF8A9492), fontSize: 14),
        prefixIcon: const Icon(Icons.search, color: corInstitucional),
        suffixIcon: _buscaController.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Limpar busca',
                icon: const Icon(Icons.close),
                onPressed: () {
                  _buscaController.clear();
                  setState(_refiltrar);
                },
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

  Widget _conteudo() {
    switch (widget.estado) {
      case EstadoBibliotecaExerciciosAdmin.carregando:
        return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator(color: corInstitucional)),
        );
      case EstadoBibliotecaExerciciosAdmin.erro:
      case EstadoBibliotecaExerciciosAdmin.semConexao:
        final semConexao =
            widget.estado == EstadoBibliotecaExerciciosAdmin.semConexao;
        return _EstadoBiblioteca(
          icone: semConexao ? Icons.cloud_off_outlined : Icons.error_outline,
          mensagem: semConexao
              ? 'Sem conexão. Confira sua internet e tente novamente.'
              : 'Não foi possível carregar os exercícios.',
          onTentarNovamente: widget.onTentarNovamente,
        );
      case EstadoBibliotecaExerciciosAdmin.vazio:
      case EstadoBibliotecaExerciciosAdmin.dados:
        final exercicios = _filtrados;
        if (exercicios.isEmpty) {
          final temBusca = _buscaController.text.trim().isNotEmpty ||
              _dificuldadesSelecionadas.isNotEmpty;
          return _ListaVazia(
            mensagem: temBusca
                ? 'Nenhum exercício encontrado para os filtros selecionados.'
                : 'Nenhum exercício disponível no momento.',
          );
        }
        final totalPaginas = totalDePaginas(exercicios.length);
        return Column(
          children: [
            _ListaExercicios(
              exercicios: itensDaPagina(exercicios, _pagina),
              onSelecionar: (exercicio) {
                final callback = widget.onSelecionarExercicio;
                if (callback != null) {
                  callback(exercicio);
                } else {
                  _avisar('Detalhes do exercício aguardando integração.');
                }
              },
            ),
            if (totalPaginas > 1) ...[
              const SizedBox(height: 16),
              PaginacaoNumerada(
                pagina: _pagina.clamp(1, totalPaginas),
                totalPaginas: totalPaginas,
                onMudarPagina: (p) => setState(() => _pagina = p),
              ),
            ],
          ],
        );
    }
  }

  /// Recalcula [_filtrados] e volta à página 1. Chamar dentro de `setState`
  /// (ou no `initState`/`didUpdateWidget`).
  void _refiltrar() {
    _pagina = 1;
    final consulta = _buscaController.text.trim().toLowerCase();
    _filtrados = widget.exercicios.where((exercicio) {
      final correspondeBusca =
          consulta.isEmpty || exercicio.nome.toLowerCase().contains(consulta);
      final correspondeDificuldade = _dificuldadesSelecionadas.isEmpty ||
          _dificuldadesSelecionadas.contains(exercicio.dificuldade);
      return correspondeBusca && correspondeDificuldade;
    }).toList();
  }

  void _alternarDificuldade(String dificuldade) {
    setState(() {
      if (!_dificuldadesSelecionadas.add(dificuldade)) {
        _dificuldadesSelecionadas.remove(dificuldade);
      }
      _refiltrar();
    });
  }

  void _abrirTreinosLivres() {
    final callback = widget.onAbrirTreinosLivres;
    if (callback != null) {
      callback();
      return;
    }
    _avisar('Treinos livres aguardando integração.');
  }

  void _abrirPersonalizados() {
    final callback = widget.onAbrirPersonalizados;
    if (callback != null) {
      callback();
      return;
    }
    _avisar('Treinos personalizados aguardando integração.');
  }

  void _navegar(int indice) {
    // Treinos é a área em que a biblioteca vive: volta para a lista.
    if (indice == 3) {
      _abrirTreinosLivres();
      return;
    }
    final callback = widget.onNavegar;
    if (callback != null) {
      callback(indice);
      return;
    }
    const destinos = ['Início', 'Pessoas', 'Aulas'];
    _avisar('A área ${destinos[indice]} aguarda integração.');
  }

  void _avisar(String mensagem) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensagem)));
  }
}

class _FiltroDificuldade extends StatelessWidget {
  const _FiltroDificuldade({
    required this.rotulo,
    required this.selecionado,
    required this.onTap,
  });

  final String rotulo;
  final bool selecionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selecionado ? corInstitucional : corSuperficieSuave,
      borderRadius: BorderRadius.circular(5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Text(
            rotulo,
            style: TextStyle(
              color: selecionado ? Colors.white : const Color(0xFF33413F),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _ListaExercicios extends StatelessWidget {
  const _ListaExercicios({
    required this.exercicios,
    required this.onSelecionar,
  });

  final List<ExercicioBibliotecaAdminItem> exercicios;
  final ValueChanged<ExercicioBibliotecaAdminItem>? onSelecionar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: Column(
        children: [
          for (var indice = 0; indice < exercicios.length; indice++) ...[
            if (indice > 0) const Divider(height: 1, color: corDivisor),
            InkWell(
              onTap: onSelecionar == null
                  ? null
                  : () => onSelecionar!(exercicios[indice]),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        exercicios[indice].nome,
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
                        exercicios[indice].dificuldadeExibicao,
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
  const _ListaVazia({required this.mensagem});

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      color: Colors.white,
      child: Text(
        mensagem,
        style: const TextStyle(fontSize: 13, color: Color(0xFF78827F)),
      ),
    );
  }
}

class _EstadoBiblioteca extends StatelessWidget {
  const _EstadoBiblioteca({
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
