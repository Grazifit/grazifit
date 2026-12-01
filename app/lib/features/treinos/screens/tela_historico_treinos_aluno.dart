// Histórico de treinos do próprio aluno: execuções dos últimos 30 dias.
// Dados de `historicoTreinosAlunoProvider` (`GET /treinos/historico`).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/cartao_lista.dart';
import '../../../core/design_system/components/entrada_cascata.dart';
import '../../../core/design_system/components/texto_apoio.dart';
import '../../../core/state/estado_async.dart';
import '../../../core/utils/datas.dart';
import '../data/treinos_professor_repository.dart';
import '../state/treinos_providers.dart';
import 'historico_treinos_screen.dart' show StatusExecucaoTreino;

class TelaHistoricoTreinosAluno extends ConsumerWidget {
  const TelaHistoricoTreinosAluno({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historico = ref.watch(historicoTreinosAlunoProvider);

    return Scaffold(
      appBar: appBarInterna(context, 'Histórico de treinos'),
      body: SafeArea(
        child: EstadoAsync<HistoricoAluno>(
          valor: historico,
          aoTentarNovamente: () => ref.invalidate(historicoTreinosAlunoProvider),
          vazio: (h) => h.execucoes.isEmpty,
          textoVazio: 'Nenhuma execução nos últimos 30 dias.',
          dados: (h) => EntradaCascata(
            chave: h,
            child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              TextoApoio(
                h.total == 1
                    ? '1 execução nos últimos 30 dias'
                    : '${h.total} execuções nos últimos 30 dias',
              ),
              const SizedBox(height: 16),
              CartaoLista(
                itens: [
                  for (final (i, e) in h.execucoes.indexed)
                    ItemCascata(
                      indice: i,
                      child: ItemLista(
                        titulo: '${e.treino}  ·  ${Datas.diaMes(e.data) ?? e.data}',
                        trailing: StatusExecucaoTreino(concluido: e.concluido),
                      ),
                    ),
                ],
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}
