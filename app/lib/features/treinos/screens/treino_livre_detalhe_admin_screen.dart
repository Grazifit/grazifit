import 'package:flutter/material.dart';

import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/botao_primario.dart';
import '../../../core/design_system/components/entrada_cascata.dart';
import '../../../core/design_system/components/escala_toque.dart';
import '../../../core/design_system/components/esqueleto_cards.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../../exercicios/state/biblioteca_exercicios_admin_state.dart';
import '../state/treino_livre_detalhe_admin_state.dart';

/// Detalhe de um treino livre na área Admin: nome, tipo e a lista de
/// exercícios (séries, repetições e carga) na ordem de execução.
class TreinoLivreDetalheAdminScreen extends StatelessWidget {
  const TreinoLivreDetalheAdminScreen({
    super.key,
    this.estado = EstadoTreinoLivreDetalheAdmin.carregando,
    this.treino,
    this.onAbrirExercicio,
    this.onTentarNovamente,
    this.onEditar,
    this.textoAcao = 'Editar treino',
  });

  final EstadoTreinoLivreDetalheAdmin estado;
  final TreinoLivreDetalheAdminData? treino;
  final ValueChanged<ExercicioBibliotecaAdminItem>? onAbrirExercicio;
  final VoidCallback? onTentarNovamente;

  /// Quando informado (e há dados), mostra o botão "Editar treino".
  final VoidCallback? onEditar;
  final String textoAcao;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Scaffold(
          appBar: appBarInterna(context, 'Treino'),
          body: SafeArea(child: _conteudo()),
          bottomNavigationBar:
              onEditar != null &&
                  estado == EstadoTreinoLivreDetalheAdmin.dados &&
                  treino != null
              ? BarraAcaoInferior(texto: textoAcao, onPressed: onEditar)
              : null,
        ),
      ),
    );
  }

  Widget _conteudo() {
    final item = treino;
    switch (estado) {
      case EstadoTreinoLivreDetalheAdmin.carregando:
        return const EsqueletoCards(rotulo: 'Carregando treino');
      case EstadoTreinoLivreDetalheAdmin.erro:
      case EstadoTreinoLivreDetalheAdmin.semConexao:
        final offline = estado == EstadoTreinoLivreDetalheAdmin.semConexao;
        return _EstadoDetalhe(
          icone: offline ? Icons.cloud_off_outlined : Icons.error_outline,
          mensagem: offline
              ? 'Sem conexão. Confira sua internet e tente novamente.'
              : 'Não foi possível carregar o treino.',
          onTentarNovamente: onTentarNovamente,
        );
      case EstadoTreinoLivreDetalheAdmin.dados:
        if (item == null) {
          return _EstadoDetalhe(
            icone: Icons.error_outline,
            mensagem: 'Treino não encontrado.',
            onTentarNovamente: onTentarNovamente,
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              item.nome,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Color(0xFF26312F),
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: corSuperficieSuave,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  item.tipoExibicao,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF46514F),
                  ),
                ),
              ),
            ),
            if (item.alunoNome != null || item.professorNome != null) ...[
              const SizedBox(height: 24),
              if (item.alunoNome != null)
                _LinhaPessoa(titulo: 'Aluno', nome: item.alunoNome!),
              if (item.alunoNome != null && item.professorNome != null)
                const SizedBox(height: 16),
              if (item.professorNome != null)
                _LinhaPessoa(titulo: 'Professor', nome: item.professorNome!),
            ],
            const SizedBox(height: 24),
            const Text(
              'Exercícios',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64706D),
              ),
            ),
            const SizedBox(height: 8),
            if (item.exercicios.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                color: Colors.white,
                child: const Text(
                  'Este treino ainda não tem exercícios.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF78827F)),
                ),
              )
            else
              EntradaCascata(
                chave: item,
                child: Material(
                color: Colors.white,
                child: Column(
                  children: [
                    for (var i = 0; i < item.exercicios.length; i++) ...[
                      if (i > 0) const Divider(height: 1, color: corDivisor),
                      ItemCascata(
                        indice: i,
                        child: _LinhaExercicio(
                        exercicio: item.exercicios[i],
                        onTap: onAbrirExercicio == null
                            ? null
                            : () => onAbrirExercicio!(
                                  item.exercicios[i].comoItemDaBiblioteca,
                                ),
                        ),
                      ),
                    ],
                  ],
                ),
                ),
              ),
          ],
        );
    }
  }
}

class _LinhaExercicio extends StatelessWidget {
  const _LinhaExercicio({required this.exercicio, this.onTap});

  final ExercicioDoTreinoAdminItem exercicio;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final resumo = exercicio.resumo;
    // Linha clicável: encolhe ao pressionar, só com ação.
    return EscalaToque(
      ativo: onTap != null,
      builder: (context, aoPressionar) => InkWell(
      onTap: onTap,
      onHighlightChanged: aoPressionar,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              child: Text(
                '${exercicio.ordem}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: corInstitucional,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercicio.nome,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF26312F),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    resumo,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF78827F),
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(Icons.chevron_right, color: corInstitucional),
          ],
        ),
      ),
      ),
    );
  }
}

class _EstadoDetalhe extends StatelessWidget {
  const _EstadoDetalhe({
    required this.icone,
    required this.mensagem,
    this.onTentarNovamente,
  });

  final IconData icone;
  final String mensagem;
  final VoidCallback? onTentarNovamente;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
      ),
    );
  }
}

/// Aluno ou professor ligado ao treino (só o treino personalizado tem).
class _LinhaPessoa extends StatelessWidget {
  const _LinhaPessoa({required this.titulo, required this.nome});

  final String titulo;
  final String nome;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64706D),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Text(
            nome,
            style: const TextStyle(fontSize: 14, color: Color(0xFF26312F)),
          ),
        ),
      ],
    );
  }
}
