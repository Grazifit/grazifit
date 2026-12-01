import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/badge_status.dart';
import '../../../core/design_system/components/botao_primario.dart';
import '../../../core/design_system/components/cartao_lista.dart';
import '../../../core/design_system/components/entrada_cascata.dart';
import '../../../core/design_system/components/texto_apoio.dart';
import '../../../core/state/estado_async.dart';
import '../../../core/utils/nomes.dart';
import '../../vinculos/state/vinculos_providers.dart';
import '../data/treinos_professor_repository.dart';
import '../state/treinos_providers.dart';
import 'montar_treino_screen.dart';
import 'pagina_treinos_professor.dart';

class TreinosAlunoScreen extends ConsumerWidget {
  const TreinosAlunoScreen({super.key, required this.idAluno});

  final int idAluno;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final treinos = ref.watch(treinosDoAlunoProvider(idAluno));
    final nome = ref.watch(alunoDetalheProvider(idAluno)).valueOrNull?.nome;

    return Scaffold(
      appBar: appBarInterna(
        context,
        nome == null ? 'Treinos' : 'Treinos de ${nomeCurto(nome)}',
      ),
      body: SafeArea(
        child: EstadoAsync<List<TreinoDoAluno>>(
          valor: treinos,
          aoTentarNovamente: () =>
              ref.invalidate(treinosDoAlunoProvider(idAluno)),
          textoVazio: 'Este aluno ainda não tem treinos.',
          // Treinos entram em cascata.
          dados: (lista) => EntradaCascata(
            chave: idAluno,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                CartaoLista(
                  itens: [
                    for (final (i, t) in lista.indexed)
                      ItemCascata(
                        indice: i,
                        child: ItemLista(
                          titulo: t.nome,
                          trailing: BadgeStatus(
                            texto: t.concluidoHoje
                                ? 'Concluído hoje'
                                : 'Não executado',
                            destaque: t.concluidoHoje,
                          ),
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => DetalheTreinoProfessor(
                                id: int.parse(t.id),
                                livre: false,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                const TextoApoio('Toque no treino para ver os exercícios.'),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: BarraAcaoInferior(
        texto: 'Montar novo treino',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<bool>(
            builder: (_) => MontarTreinoScreen(idAluno: idAluno),
          ),
        ),
      ),
    );
  }
}
