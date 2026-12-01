// app/lib/features/pessoas/widgets/esqueleto_perfil_aluno.dart
//
// Skeleton específico do Perfil do aluno. A tela monta o
// conteúdo real (cabeçalho, campos e botões) com o perfil FICTÍCIO abaixo, e o
// `Skeletonizer` troca textos por ossos. Assim o skeleton tem as mesmas alturas
// do conteúdo final. Nenhum dado real passa por aqui.

import 'package:flutter/widgets.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/design_system/components/esqueleto_cards.dart';
import '../data/perfil_aluno.dart';

/// Perfil fictício, só para dar forma ao skeleton.
const perfilFicticioAluno = PerfilAluno(
  nome: 'Nome do aluno',
  desde: '00/00/0000',
  email: 'email@exemplo.com',
  telefone: '00000000000',
  cpf: '00000000000',
  nascimento: '00/00/0000',
);

/// Skeleton do conteúdo da tela Perfil do aluno.
class EsqueletoPerfilAluno extends StatelessWidget {
  const EsqueletoPerfilAluno({super.key, required this.construir});

  /// Monta o mesmo conteúdo da tela, com o perfil recebido.
  final Widget Function(PerfilAluno perfil) construir;

  @override
  Widget build(BuildContext context) {
    return Esqueleto(
      child: Skeletonizer(
        effect: efeitoEsqueleto(context),
        child: construir(perfilFicticioAluno),
      ),
    );
  }
}
