import 'package:flutter/material.dart';

import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/botao_primario.dart';
import '../../../core/design_system/components/campo_busca.dart';
import '../../../core/design_system/components/entrada_cascata.dart';
import '../../../core/design_system/components/escala_toque.dart';
import '../../../core/design_system/components/esqueleto_cards.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../state/treinos_personalizados_admin_state.dart';

/// Lista com busca para escolher um aluno ou um professor ao montar ou editar
/// um treino. Mesmo desenho da seleção de exercícios: busca no topo e os
/// itens num cartão branco com divisores. Tocar num item o devolve.
class SelecaoPessoaAdminScreen extends StatefulWidget {
  const SelecaoPessoaAdminScreen({
    super.key,
    required this.titulo,
    required this.hintBusca,
    this.estado = EstadoSelecaoPessoaAdmin.carregando,
    this.pessoas = const [],
    this.selecionadoId,
    this.onSelecionar,
    this.onTentarNovamente,
    this.onVincularAluno,
  });

  final String titulo;
  final String hintBusca;
  final EstadoSelecaoPessoaAdmin estado;
  final List<PessoaAdminItem> pessoas;

  /// Quem já está escolhido, marcado na lista.
  final int? selecionadoId;
  final ValueChanged<PessoaAdminItem>? onSelecionar;
  final VoidCallback? onTentarNovamente;
  final VoidCallback? onVincularAluno;

  @override
  State<SelecaoPessoaAdminScreen> createState() =>
      _SelecaoPessoaAdminScreenState();
}

class _SelecaoPessoaAdminScreenState extends State<SelecaoPessoaAdminScreen> {
  final _busca = TextEditingController();

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  List<PessoaAdminItem> get _filtradas {
    final consulta = _busca.text.trim().toLowerCase();
    if (consulta.isEmpty) return widget.pessoas;
    return widget.pessoas
        .where((p) => p.nome.toLowerCase().contains(consulta))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Scaffold(
          appBar: appBarInterna(context, widget.titulo),
          bottomNavigationBar: widget.onVincularAluno == null
              ? null
              : BarraAcaoInferior(
                  texto: 'Vincular aluno',
                  onPressed: widget.onVincularAluno,
                ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                CampoBusca(
                  controller: _busca,
                  hint: widget.hintBusca,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 16),
                _conteudo(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _conteudo() {
    switch (widget.estado) {
      case EstadoSelecaoPessoaAdmin.carregando:
        return const EsqueletoCards(
          rotulo: 'Carregando lista',
          recuoLateral: false,
        );
      case EstadoSelecaoPessoaAdmin.erro:
      case EstadoSelecaoPessoaAdmin.semConexao:
        final offline = widget.estado == EstadoSelecaoPessoaAdmin.semConexao;
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(
                offline ? Icons.cloud_off_outlined : Icons.error_outline,
                size: 32,
                color: corInstitucional,
              ),
              const SizedBox(height: 12),
              Text(
                offline
                    ? 'Sem conexão. Confira sua internet e tente novamente.'
                    : 'Não foi possível carregar a lista.',
                textAlign: TextAlign.center,
              ),
              if (widget.onTentarNovamente != null) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: widget.onTentarNovamente,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ],
          ),
        );
      case EstadoSelecaoPessoaAdmin.vazio:
      case EstadoSelecaoPessoaAdmin.dados:
        final pessoas = _filtradas;
        if (pessoas.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            child: Text(
              _busca.text.trim().isEmpty
                  ? 'Nenhum cadastro disponível no momento.'
                  : 'Nenhum resultado para a busca.',
              style: const TextStyle(fontSize: 13, color: Color(0xFF78827F)),
            ),
          );
        }
        // Só a lista recebida troca a chave: digitar na busca não reinicia a
        // cascata (a lista não some e volta a cada tecla).
        return EntradaCascata(
          chave: widget.pessoas,
          child: Material(
          color: Colors.white,
          child: Column(
            children: [
              for (var i = 0; i < pessoas.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: corDivisor),
                ItemCascata(
                  indice: i,
                  child: EscalaToque(
                  ativo: widget.onSelecionar != null,
                  builder: (context, aoPressionar) => InkWell(
                  onTap: widget.onSelecionar == null
                      ? null
                      : () => widget.onSelecionar!(pessoas[i]),
                  onHighlightChanged: aoPressionar,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            pessoas[i].nome,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF26312F),
                            ),
                          ),
                        ),
                        if (pessoas[i].id == widget.selecionadoId)
                          const Icon(
                            Icons.check,
                            size: 20,
                            color: corInstitucional,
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
          ),
        );
    }
  }
}
