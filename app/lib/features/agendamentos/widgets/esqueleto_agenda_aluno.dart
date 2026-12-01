// app/lib/features/agendamentos/widgets/esqueleto_agenda_aluno.dart
//
// Skeleton específico da Agenda do aluno. A tela monta a lista
// real de cards com as aulas FICTÍCIAS abaixo, e o `Skeletonizer` troca textos
// e ícones por ossos. Assim o skeleton tem exatamente as alturas dos cards
// reais. Nenhum dado real passa por aqui: o leitor de
// tela só ouve "Carregando..." e o toque fica desligado (`Esqueleto`).

import 'package:flutter/widgets.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/design_system/components/esqueleto_cards.dart';
import '../data/aula.dart';

/// Aulas fictícias, só para dar forma ao skeleton.
final aulasFicticiasAgendaAluno = List<Aula>.unmodifiable([
  for (var i = 0; i < 4; i++)
    Aula(
      id: -1 - i,
      data: '2000-01-01',
      // Textos curtos de uma linha: mesma altura do card real, sem estourar
      // a largura em telas estreitas (320 px).
      horarioInicio: '00',
      horarioFim: '00',
      categoria: 'Aula',
      tipo: 'Tipo',
      vagasOcupadas: 0,
      vagasTotais: 10,
      professor: 'Professor',
    ),
]);

/// Skeleton da lista de aulas da Agenda do aluno.
class EsqueletoAgendaAluno extends StatelessWidget {
  const EsqueletoAgendaAluno({super.key, required this.construir});

  /// Monta a mesma lista de cards da tela, com as aulas recebidas.
  final Widget Function(List<Aula> aulas) construir;

  @override
  Widget build(BuildContext context) {
    return Esqueleto(
      child: Skeletonizer(
        effect: efeitoEsqueleto(context),
        child: construir(aulasFicticiasAgendaAluno),
      ),
    );
  }
}
