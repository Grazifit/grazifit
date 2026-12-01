import 'package:flutter/material.dart';

import '../../../core/design_system/components/barra_navegacao_admin.dart';
import '../../../core/design_system/components/entrada_cascata.dart';
import '../../../core/design_system/components/escala_toque.dart';
import '../../../core/design_system/components/esqueleto_cards.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../state/treinos_personalizados_admin_state.dart';
import '../widgets/abas_treinos_admin.dart';
import '../widgets/lista_treinos_filtravel.dart';

/// Lista de treinos personalizados na área do Admin: cada um é de um aluno e
/// de um professor. Os dados e a navegação vêm da composição em
/// `pagina_treinos_personalizados_admin.dart`.
class TreinosPersonalizadosAdminScreen extends StatelessWidget {
  const TreinosPersonalizadosAdminScreen({
    super.key,
    this.estado = EstadoTreinosPersonalizadosAdmin.vazio,
    this.treinos = const [],
    this.onAbrirTreino,
    this.onAbrirTreinosLivres,
    this.onAbrirExercicios,
    this.onNovoTreino,
    this.onTentarNovamente,
    this.onNavegar,
    this.mostrarNavegacaoInferior = true,
  });

  final EstadoTreinosPersonalizadosAdmin estado;
  final List<TreinoPersonalizadoAdminItem> treinos;
  final ValueChanged<TreinoPersonalizadoAdminItem>? onAbrirTreino;
  final VoidCallback? onAbrirTreinosLivres;
  final VoidCallback? onAbrirExercicios;

  /// Quando informado, mostra o botão "Novo treino".
  final VoidCallback? onNovoTreino;
  final VoidCallback? onTentarNovamente;

  /// Rodapé: outra área do Admin (0 Início, 1 Pessoas, 2 Aulas).
  final ValueChanged<int>? onNavegar;
  final bool mostrarNavegacaoInferior;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Scaffold(
          floatingActionButton: onNovoTreino == null
              ? null
              : FloatingActionButton.extended(
                  // Tag própria: a tag padrão repetida quebra a animação de rota.
                  heroTag: 'novo-treino-personalizado',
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
                        atual: 2,
                        onTreinosLivres: onAbrirTreinosLivres,
                        onExercicios: onAbrirExercicios,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Exclusivos de cada aluno e professor',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF78827F),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _conteudo(),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: mostrarNavegacaoInferior
              ? BarraNavegacaoAdmin(
                  destinoAtual: 3,
                  onSelecionar: (indice) {
                    if (indice == 3) {
                      onAbrirTreinosLivres?.call();
                    } else {
                      onNavegar?.call(indice);
                    }
                  },
                )
              : null,
        ),
      ),
    );
  }

  Widget _conteudo() {
    switch (estado) {
      case EstadoTreinosPersonalizadosAdmin.carregando:
        return const EsqueletoCards(
          rotulo: 'Carregando treinos',
          recuoLateral: false,
        );
      case EstadoTreinosPersonalizadosAdmin.erro:
      case EstadoTreinosPersonalizadosAdmin.semConexao:
        final offline = estado == EstadoTreinosPersonalizadosAdmin.semConexao;
        return _EstadoTreinos(
          icone: offline ? Icons.cloud_off_outlined : Icons.error_outline,
          mensagem: offline
              ? 'Sem conexão. Confira sua internet e tente novamente.'
              : 'Não foi possível carregar os treinos personalizados.',
          onTentarNovamente: onTentarNovamente,
        );
      case EstadoTreinosPersonalizadosAdmin.vazio:
      case EstadoTreinosPersonalizadosAdmin.dados:
        if (treinos.isEmpty) return const _ListaVazia();
        return ListaTreinosFiltravel<TreinoPersonalizadoAdminItem>(
          itens: treinos,
          nomeDe: (t) => t.nome,
          tipoDe: (t) => t.tipo,
          // A página é uma lista nova a cada build: a chave usa os itens, e
          // só muda com busca, filtro ou página.
          construirLista: (daPagina) => EntradaCascata(
            chave: Object.hashAll(daPagina),
            child:
                _ListaTreinos(treinos: daPagina, onSelecionar: onAbrirTreino),
          ),
        );
    }
  }
}

class _ListaTreinos extends StatelessWidget {
  const _ListaTreinos({required this.treinos, required this.onSelecionar});

  final List<TreinoPersonalizadoAdminItem> treinos;
  final ValueChanged<TreinoPersonalizadoAdminItem>? onSelecionar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: Column(
        children: [
          for (var indice = 0; indice < treinos.length; indice++) ...[
            if (indice > 0) const Divider(height: 1, color: corDivisor),
            ItemCascata(
              indice: indice,
              child: EscalaToque(
              ativo: onSelecionar != null,
              builder: (context, aoPressionar) => InkWell(
              onTap: onSelecionar == null
                  ? null
                  : () => onSelecionar!(treinos[indice]),
              onHighlightChanged: aoPressionar,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            treinos[indice].nome,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF26312F),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            treinos[indice].vinculados,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF78827F),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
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
        'Nenhum treino personalizado no momento.',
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
