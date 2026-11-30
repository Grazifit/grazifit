// app/lib/features/aulas/screens/detalhe_aula_screen.dart
//
// Detalhe da aula (professor): aula, alunos agendados, chamada e cancelamento.
// Dados de `detalheAulaProvider(idAula)`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/dtos/aula_serializer.dart' show dataParaJson;

import '../../../core/data/repositorios.dart';
import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/badge_status.dart';
import '../../../core/design_system/components/cartao_lista.dart';
import '../../../core/design_system/components/dialogo_confirmacao.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../../../core/state/estado_async.dart';
import '../../../core/utils/datas.dart';
import '../../agendamentos/screens/chamada_screen.dart';
import '../../auth/state/auth_controller.dart';
import '../data/aulas_professor_repository.dart';
import '../state/aulas_providers.dart';
import '../widgets/cartao_aula.dart';

class DetalheAulaScreen extends ConsumerWidget {
  const DetalheAulaScreen({super.key, required this.idAula, this.onEditar});

  final int idAula;

  /// Abre a edição da aula (só admin). Nulo esconde o botão.
  final Future<void> Function(AulaProfessorDetalhe detalhe)? onEditar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detalhe = ref.watch(detalheAulaProvider(idAula));
    final d = detalhe.valueOrNull;
    if (d != null) return _DetalheAulaConteudo(detalhe: d, onEditar: onEditar);

    return Scaffold(
      appBar: appBarInterna(context, 'Detalhe da aula'),
      body: SafeArea(
        child: EstadoAsync<AulaProfessorDetalhe>(
          valor: detalhe,
          aoTentarNovamente: () => ref.invalidate(detalheAulaProvider(idAula)),
          vazio: (_) => false,
          dados: (_) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _DetalheAulaConteudo extends ConsumerStatefulWidget {
  const _DetalheAulaConteudo({required this.detalhe, this.onEditar});

  final AulaProfessorDetalhe detalhe;
  final Future<void> Function(AulaProfessorDetalhe detalhe)? onEditar;

  @override
  ConsumerState<_DetalheAulaConteudo> createState() =>
      _DetalheAulaConteudoState();
}

// Cores e fonte do frame "Detalhe da aula — Professor" (Figma 08 — Prototypes).
const _fonteDetalhe = 'Barlow';
const _corFundoTelaDetalhe = Color(0xFFEBE9E8);
const _corTextoApoioDetalhe = Color(0xFF6C7977);

class _DetalheAulaConteudoState extends ConsumerState<_DetalheAulaConteudo> {
  late bool _cancelada = widget.detalhe.aula.cancelada;
  late String? _dataCancelamento = widget.detalhe.aula.dataCancelamento;

  int get _idAula => widget.detalhe.aula.idAula;

  /// Chamada é para professor e admin; aluno não a vê.
  bool get _podeFazerChamada {
    final papel = ref.watch(authControllerProvider).sessao?.papel;
    return papel == 'professor' || papel == 'admin';
  }

  /// Cancelamento em andamento (diálogo ou envio); bloqueia novo toque.
  bool _cancelando = false;

  String get _avisoCancelamento {
    final n = widget.detalhe.totalAlunos;
    final agendados = n == 1 ? '1 aluno está agendado' : '$n alunos estão agendados';
    return '$agendados. Os agendamentos são cancelados junto e cada aluno '
        'recebe o aviso.';
  }

  String _rotuloAluno(AlunoNaAula aluno) {
    if (_cancelada) return 'Cancelado';
    return switch (aluno.status) {
      'presente' => 'Presente',
      'faltou' => 'Faltou',
      _ => 'Agendado',
    };
  }

  Future<void> _fazerChamada() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ChamadaScreen(idAula: _idAula)),
    );
    if (mounted) ref.invalidate(detalheAulaProvider(_idAula));
  }

  /// Volta da edição com dados novos: recarrega o detalhe e a agenda.
  Future<void> _editar() async {
    final editar = widget.onEditar;
    if (editar == null) return;
    await editar(widget.detalhe);
    if (!mounted) return;
    ref.invalidate(detalheAulaProvider(_idAula));
    ref.invalidate(agendaProfessorProvider);
  }

  Future<void> _confirmarCancelamento() async {
    if (_cancelando) return;
    setState(() => _cancelando = true);
    try {
      final confirmou = await mostrarDialogoConfirmacao(
        context,
        titulo: 'Cancelar aula?',
        texto: _avisoCancelamento,
        acao: 'Cancelar aula',
        destrutivo: true,
      );
      if (!confirmou || !mounted) return;
      final mensagem = ScaffoldMessenger.of(context);
      try {
        await Repositorios.aulasProfessor.cancelar(_idAula);
      } on ApiException catch (erro) {
        mensagem.showSnackBar(SnackBar(content: Text(mensagemDoErro(erro))));
        return;
      }
      ref.invalidate(agendaProfessorProvider);
      ref.invalidate(detalheAulaProvider(_idAula));
      if (mounted) {
        setState(() {
          _cancelada = true;
          _dataCancelamento ??= dataParaJson(DateTime.now());
        });
      }
    } finally {
      if (mounted) setState(() => _cancelando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final aula = widget.detalhe.aula;
    return Scaffold(
      backgroundColor: _corFundoTelaDetalhe,
      appBar: appBarInterna(context, 'Detalhe da aula'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            if (_cancelada) ...[
              _BannerCancelada(
                texto: 'Aula cancelada por você em ${Datas.diaMes(_dataCancelamento) ?? ''}',
              ),
              const SizedBox(height: 16),
            ],
            CartaoAula(
              horario: aula.horario,
              modalidade: aula.modalidade,
              tipo: aula.tipo,
              professor: aula.professor,
              vagasOcupadas: aula.vagasOcupadas,
              vagasTotais: aula.vagasTotais,
              status: _cancelada ? StatusAula.cancelada : StatusAula.normal,
            ),
            const SizedBox(height: 16),
            Text(
              'Alunos agendados (${widget.detalhe.totalAlunos})',
              style: const TextStyle(
                fontFamily: _fonteDetalhe,
                fontSize: 14,
                height: 20 / 14,
                fontWeight: FontWeight.w500,
                color: _corTextoApoioDetalhe,
              ),
            ),
            const SizedBox(height: 16),
            CartaoLista(
              itens: [
                for (final aluno in widget.detalhe.alunos)
                  ItemLista(
                    titulo: aluno.nome,
                    trailing: BadgeStatus(texto: _rotuloAluno(aluno)),
                  ),
              ],
            ),
          ],
        ),
      ),
      // Aula cancelada: professor não vê ações; admin vê Chamada e Editar desabilitadas.
      bottomNavigationBar: _cancelada && widget.onEditar == null
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_podeFazerChamada) ...[
                    SizedBox(
                      height: 48,
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: corInstitucional,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          textStyle: const TextStyle(
                            fontFamily: _fonteDetalhe,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        onPressed: _cancelada ? null : _fazerChamada,
                        child: const Text('Fazer chamada'),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (widget.onEditar != null) ...[
                    SizedBox(
                      height: 48,
                      width: double.infinity,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: corInstitucional,
                          side: const BorderSide(color: corInstitucional),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          textStyle: const TextStyle(
                            fontFamily: _fonteDetalhe,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        onPressed: _cancelada ? null : _editar,
                        // TODO(produto): texto do botão Editar (Figma não tem).
                        child: const Text('Editar'),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (!_cancelada) SizedBox(
                    height: 48,
                    width: double.infinity,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: corInstitucional,
                        textStyle: const TextStyle(
                          fontFamily: _fonteDetalhe,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      onPressed: _cancelando ? null : _confirmarCancelamento,
                      child: const Text('Cancelar esta aula'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _BannerCancelada extends StatelessWidget {
  const _BannerCancelada({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: corErro,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          const Icon(Icons.cancel_outlined, size: 20, color: Colors.white),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(fontSize: 13, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
