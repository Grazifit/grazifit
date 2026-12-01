// app/lib/features/treinos/widgets/esqueleto_treino_aluno.dart
//
// Skeleton específico da tela Treinos do aluno. A tela monta o
// conteúdo real (seções, linhas e card do histórico) com os treinos FICTÍCIOS
// abaixo, e o `Skeletonizer` troca textos por ossos. Assim o skeleton tem as
// mesmas alturas do conteúdo final. Nenhum dado real passa por aqui.

import 'package:flutter/widgets.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/design_system/components/esqueleto_cards.dart';
import '../data/treino_resumo.dart';

/// Treinos fictícios, só para dar forma ao skeleton.
const treinosFicticiosAluno = TreinosDoAluno(
  // Texto curto: o título da seção fica em uma linha, como no caso comum.
  professor: 'Professor',
  treinosDoProfessor: [
    TreinoResumo(id: '-1', nome: 'Nome do treino', objetivo: 'Objetivo'),
    TreinoResumo(id: '-2', nome: 'Nome do treino', objetivo: 'Objetivo'),
    TreinoResumo(id: '-3', nome: 'Nome do treino', objetivo: 'Objetivo'),
  ],
  treinosLivres: [
    TreinoResumo(id: '-4', nome: 'Nome do treino', objetivo: 'Objetivo'),
    TreinoResumo(id: '-5', nome: 'Nome do treino', objetivo: 'Objetivo'),
  ],
);

/// Skeleton do conteúdo da tela Treinos do aluno.
class EsqueletoTreinoAluno extends StatelessWidget {
  const EsqueletoTreinoAluno({super.key, required this.construir});

  /// Monta o mesmo conteúdo da tela, com os treinos recebidos.
  final Widget Function(TreinosDoAluno dados) construir;

  @override
  Widget build(BuildContext context) {
    return Esqueleto(
      child: Skeletonizer(
        effect: efeitoEsqueleto(context),
        child: construir(treinosFicticiosAluno),
      ),
    );
  }
}
