// app/lib/features/vinculos/widgets/esqueleto_meus_alunos.dart
//
// Skeletons específicos de Meus alunos. A busca e os chips já
// ficam na tela durante o carregamento (estão fora do `EstadoAsync`); aqui
// estão os dois blocos que dependem dos dados:
// - a linha de resumo "N alunos com vínculo ativo" (reserva a mesma altura,
//   para a busca não descer quando os dados chegam);
// - a lista: o mesmo `CartaoListaVirtualizado` + `ItemLista` da tela.
// Assim nada "pula" ao trocar o skeleton pelos dados.
//
// Segurança: só dados fictícios, nunca dados reais.

import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/design_system/components/cartao_lista.dart';
import '../../../core/design_system/components/esqueleto_cards.dart';
import '../../../core/design_system/components/texto_apoio.dart';
import '../../../core/state/estado_async.dart';

/// Linha de resumo em carregamento. A altura vem do próprio `TextoApoio`
/// (invisível), então é a mesma da linha final em qualquer fonte; por cima,
/// um osso com brilho.
class EsqueletoContagemAlunos extends StatelessWidget {
  const EsqueletoContagemAlunos({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Visibility(
          visible: false,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: TextoApoio('0 alunos com vínculo ativo'),
        ),
        // Fora da árvore de semântica: a lista logo abaixo já anuncia
        // "Carregando...", e o leitor de tela não deve repetir o aviso.
        const Positioned.fill(
          child: ExcludeSemantics(
            child: Esqueleto(
              rotulo: TextosEstado.carregando,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  child: Bone(height: 12, uniRadius: 4),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Lista de alunos em carregamento, com o mesmo componente da lista real.
class EsqueletoListaMeusAlunos extends StatelessWidget {
  const EsqueletoListaMeusAlunos({super.key, this.quantidade = 5});

  final int quantidade;

  @override
  Widget build(BuildContext context) {
    return Esqueleto(
      rotulo: TextosEstado.carregando,
      child: Skeletonizer(
        effect: efeitoEsqueleto(context),
        child: CartaoListaVirtualizado(
          quantidade: quantidade,
          construirItem: (context, index) => const ItemLista(
            titulo: 'Nome do aluno',
            subtitulo: 'Última avaliação em 00/00/0000',
          ),
        ),
      ),
    );
  }
}
