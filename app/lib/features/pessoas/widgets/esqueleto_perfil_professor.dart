// app/lib/features/pessoas/widgets/esqueleto_perfil_professor.dart
//
// Skeleton específico do Perfil do professor: a tela monta o
// MESMO layout dos dados (banner, cartão de dados e botões) com o professor
// fictício abaixo, e este widget o transforma em ossos. Assim cada bloco tem
// a mesma altura do final e nada "pula" quando os dados chegam.
//
// Segurança: só dados fictícios. Nunca passe dados reais (cache, outro
// usuário) para o skeleton; o leitor de tela só ouve "Carregando...".

import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/design_system/components/esqueleto_cards.dart';
import '../../../core/state/estado_async.dart';
import '../data/professor_repository.dart';

/// Professor fictício usado só para dar forma ao skeleton.
const professorFicticio = Professor(
  idProfessor: 0,
  nome: 'Nome do professor',
  email: 'email@exemplo.com',
  telefone: '00000000000',
  status: true,
  cpf: '00000000000',
  desde: '00/00/0000',
);

class EsqueletoPerfilProfessor extends StatelessWidget {
  const EsqueletoPerfilProfessor({super.key, required this.conteudo});

  /// Layout real da tela montado com [professorFicticio].
  final Widget conteudo;

  @override
  Widget build(BuildContext context) {
    return Esqueleto(
      rotulo: TextosEstado.carregando,
      child: Skeletonizer(effect: efeitoEsqueleto(context), child: conteudo),
    );
  }
}
