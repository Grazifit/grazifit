import 'package:flutter/material.dart';

import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/botao_primario.dart';
import '../../../core/design_system/components/esqueleto_cards.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../state/exercicio_detalhe_admin_state.dart';

/// Detalhe de um exercício da biblioteca, na área Admin. Os dados, o "tentar
/// novamente" e a edição vêm da composição em `paginas_admin.dart`.
class ExercicioDetalheAdminScreen extends StatelessWidget {
  const ExercicioDetalheAdminScreen({
    super.key,
    this.estado = EstadoExercicioDetalheAdmin.carregando,
    this.exercicio,
    this.onTentarNovamente,
    this.onEditar,
  });

  final EstadoExercicioDetalheAdmin estado;
  final ExercicioDetalheAdminItem? exercicio;
  final VoidCallback? onTentarNovamente;

  /// Quando informado (e há dados), mostra o botão "Editar exercício".
  final VoidCallback? onEditar;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Scaffold(
          appBar: appBarInterna(context, 'Exercício'),
          body: SafeArea(child: _conteudo()),
          bottomNavigationBar:
              onEditar != null &&
                  estado == EstadoExercicioDetalheAdmin.dados &&
                  exercicio != null
              ? BarraAcaoInferior(texto: 'Editar exercício', onPressed: onEditar)
              : null,
        ),
      ),
    );
  }

  Widget _conteudo() {
    final item = exercicio;
    switch (estado) {
      case EstadoExercicioDetalheAdmin.carregando:
        return const EsqueletoCards(
          quantidade: 2,
          rotulo: 'Carregando exercício',
        );
      case EstadoExercicioDetalheAdmin.erro:
      case EstadoExercicioDetalheAdmin.semConexao:
        final offline = estado == EstadoExercicioDetalheAdmin.semConexao;
        return _EstadoDetalhe(
          icone: offline ? Icons.cloud_off_outlined : Icons.error_outline,
          mensagem: offline
              ? 'Sem conexão. Confira sua internet e tente novamente.'
              : 'Não foi possível carregar o exercício.',
          onTentarNovamente: onTentarNovamente,
        );
      case EstadoExercicioDetalheAdmin.dados:
        if (item == null) {
          return _EstadoDetalhe(
            icone: Icons.error_outline,
            mensagem: 'Exercício não encontrado.',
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
                  item.dificuldadeExibicao,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF46514F),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _Secao(titulo: 'Instruções', texto: item.instrucoes),
            if ((item.descricao ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 20),
              _Secao(titulo: 'Descrição', texto: item.descricao!),
            ],
          ],
        );
    }
  }
}

class _Secao extends StatelessWidget {
  const _Secao({required this.titulo, required this.texto});

  final String titulo;
  final String texto;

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
            texto,
            style: const TextStyle(fontSize: 14, color: Color(0xFF26312F)),
          ),
        ),
      ],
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
