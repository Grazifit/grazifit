// app/lib/features/vinculos/screens/aluno_detalhe_screen.dart
//
// Detalhe do aluno vinculado (professor): vínculo, saúde só leitura e
// atalhos de acompanhamento. Dados de `alunoDetalheProvider(idAluno)`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/dtos/vinculo_dto.dart';

import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/cartao_lista.dart';
import '../../../core/design_system/components/entrada_cascata.dart';
import '../../../core/design_system/components/escala_toque.dart';
import '../../../core/design_system/components/texto_apoio.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../../../core/state/estado_async.dart';
import '../../../core/utils/datas.dart';
import '../state/vinculos_providers.dart';
import '../widgets/estilo_vinculos.dart';
import '../../avaliacoes/screens/avaliacao_fisica_professor_screen.dart';
import '../../treinos/screens/historico_treinos_screen.dart';
import '../../treinos/screens/treinos_aluno_screen.dart';

class AlunoDetalheScreen extends ConsumerStatefulWidget {
  const AlunoDetalheScreen({super.key, required this.idAluno});

  final int idAluno;

  @override
  ConsumerState<AlunoDetalheScreen> createState() => _AlunoDetalheScreenState();
}

class _AlunoDetalheScreenState extends ConsumerState<AlunoDetalheScreen> {
  bool _saudeAberta = true;

  /// Junta restrição médica e observação de saúde, só o que existir.
  String _textoSaude(AlunoVinculadoDto a) {
    final partes = [
      a.restricaoMedica,
      a.observacaoSaude,
    ].whereType<String>().where((t) => t.trim().isNotEmpty).toList();
    return partes.isEmpty
        ? 'Nenhuma informação registrada.'
        : partes.join('\n\n');
  }

  String _subtituloAvaliacao(AlunoVinculadoDto a) {
    final dia = Datas.diaMesAno(a.ultimaAvaliacao);
    if (dia == null) return 'Sem avaliação registrada';
    final imc = a.imc == null
        ? ''
        : ' · IMC ${a.imc!.toStringAsFixed(1).replaceAll('.', ',')}';
    return 'Última em $dia$imc';
  }

  @override
  Widget build(BuildContext context) {
    final aluno = ref.watch(alunoDetalheProvider(widget.idAluno));

    return Scaffold(
      appBar: appBarInterna(context, aluno.valueOrNull?.nome ?? 'Aluno'),
      body: SafeArea(
        child: EstadoAsync<AlunoVinculadoDto>(
          valor: aluno,
          aoTentarNovamente: () =>
              ref.invalidate(alunoDetalheProvider(widget.idAluno)),
          vazio: (_) => false,
          dados: _conteudo,
        ),
      ),
    );
  }

  Widget _conteudo(AlunoVinculadoDto a) {
    final desde = Datas.diaMesAno(a.vinculoDesde);
    // Ações de acompanhamento entram em cascata.
    return EntradaCascata(
      chave: a.idAluno,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          if (desde != null) TextoApoio('Vínculo ativo desde $desde'),
          const SizedBox(height: 24),
          // Encolhe um pouco ao tocar.
          EscalaToque(
            ativo: true,
            builder: (context, aoPressionar) => InkWell(
              onTap: () => setState(() => _saudeAberta = !_saudeAberta),
              onHighlightChanged: aoPressionar,
              overlayColor: overlayMarcaVinculos,
              splashColor: splashMarcaVinculos,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Informações de saúde',
                      style: TextStyle(fontSize: 14, color: Colors.black87),
                    ),
                    Icon(
                      _saudeAberta
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      color: corInstitucional,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Só leitura: o professor não edita a saúde do aluno.
          if (_saudeAberta)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _textoSaude(a),
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: corInstitucional.withValues(alpha: 0.8),
                ),
              ),
            ),
          const SizedBox(height: 20),
          const Text(
            'Acompanhamento',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: corInstitucional,
            ),
          ),
          const SizedBox(height: 10),
          CartaoLista(
            itens: [
              ItemCascata(
                indice: 0,
                child: ItemLista(
                  titulo: 'Treinos do aluno',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => TreinosAlunoScreen(idAluno: a.idAluno),
                    ),
                  ),
                ),
              ),
              ItemCascata(
                indice: 1,
                child: ItemLista(
                  titulo: 'Avaliação física',
                  subtitulo: _subtituloAvaliacao(a),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          AvaliacaoFisicaProfessorScreen(idAluno: a.idAluno),
                    ),
                  ),
                ),
              ),
              ItemCascata(
                indice: 2,
                child: ItemLista(
                  titulo: 'Histórico de treinos',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          HistoricoTreinosScreen(idAluno: a.idAluno),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
