// app/lib/features/pessoas/screens/perfil_professor_screen.dart
//
// Perfil do professor: mesma estrutura e estilo do perfil do aluno
// (cabeçalho com a logo, campos de dados, "Editar perfil" e "Sair da conta"),
// só que com o cabeçalho verde. A barra inferior (Agenda / Alunos / Perfil)
// vem do design system.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/barra_navegacao.dart';
import '../../../core/design_system/components/dialogo_confirmacao.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../../../core/state/estado_async.dart';
import '../../../core/utils/formatadores.dart';
import '../../auth/state/auth_controller.dart';
import '../data/professor_repository.dart';
import '../state/perfil_professor_providers.dart';
import '../widgets/blocos_perfil.dart';
import '../widgets/esqueleto_perfil_professor.dart';
import 'editar_perfil_professor_screen.dart';

/// Chaves dos blocos do perfil (testes de layout do skeleton).
const chaveBannerPerfilProfessor = ValueKey('perfil_professor.banner');
const chaveDadosPerfilProfessor = ValueKey('perfil_professor.dados');
const chaveEditarPerfilProfessor = ValueKey('perfil_professor.editar');
const chaveSairPerfilProfessor = ValueKey('perfil_professor.sair');

class PerfilProfessorScreen extends ConsumerWidget {
  const PerfilProfessorScreen({
    super.key,
    this.mostrarNavegacaoInferior = true,
  });

  final bool mostrarNavegacaoInferior;

  /// Valor de exibição para dados ausentes.
  static const _semDado = '—';

  /// Valor vazio ou ausente vira o traço, igual aos campos do perfil do aluno.
  static String _valorOuTraco(String? valor) =>
      (valor == null || valor.trim().isEmpty) ? _semDado : valor;

  /// Mesmo fluxo do `BotaoSair`: confirma e encerra a sessão; o guard de
  /// rotas leva para o login.
  Future<void> _sair(BuildContext context, WidgetRef ref) async {
    final sair = await mostrarDialogoConfirmacao(
      context,
      titulo: 'Sair da conta?',
      acao: 'Sair',
      destrutivo: true,
    );
    if (sair) {
      await ref.read(authControllerProvider.notifier).sair();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(perfilProfessorProvider);
    // Se o perfil não carregar, o professor ainda consegue sair por aqui.
    final falhou = perfil.hasError && !perfil.isLoading;

    return Scaffold(
      backgroundColor: fundoTelaPerfil,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: EstadoAsync<Professor>(
                valor: perfil,
                aoTentarNovamente: () => ref.invalidate(perfilProfessorProvider),
                vazio: (_) => false,
                // Mesmo layout, só com dados fictícios.
                esqueleto: EsqueletoPerfilProfessor(
                  conteudo: _conteudo(context, ref, professorFicticio),
                ),
                dados: (p) => _conteudo(context, ref, p),
              ),
            ),
            if (falhou)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: BotaoSairPerfil(
                  key: chaveSairPerfilProfessor,
                  onPressed: () => _sair(context, ref),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: mostrarNavegacaoInferior
          ? const BarraNavegacao(indiceAtual: 2)
          : null,
    );
  }

  Widget _conteudo(BuildContext context, WidgetRef ref, Professor p) {
    return Column(
      children: [
        CabecalhoPerfil(
          key: chaveBannerPerfilProfessor,
          cor: corInstitucional,
          nome: p.nome,
          subtitulo: p.desde == null
              ? 'Professor(a)'
              : 'Professor(a) desde ${p.desde}',
          logoSemFundo: true,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  key: chaveDadosPerfilProfessor,
                  children: [
                    CampoPerfil(valor: _valorOuTraco(p.email), rotulo: 'E-mail'),
                    const SizedBox(height: 10),
                    CampoPerfil(
                      valor: _valorOuTraco(Formatadores.telefone(p.telefone)),
                      rotulo: 'Telefone',
                    ),
                    const SizedBox(height: 10),
                    CampoPerfil(
                      valor: _valorOuTraco(
                        p.cpf == null ? null : Formatadores.cpf(p.cpf!),
                      ),
                      rotulo: 'CPF',
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                BotaoEditarPerfil(
                  key: chaveEditarPerfilProfessor,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => EditarPerfilProfessorScreen(professor: p),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                BotaoSairPerfil(
                  key: chaveSairPerfilProfessor,
                  onPressed: () => _sair(context, ref),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
