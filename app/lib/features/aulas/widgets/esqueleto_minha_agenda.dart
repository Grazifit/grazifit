// app/lib/features/aulas/widgets/esqueleto_minha_agenda.dart
//
// Skeleton específico da Minha agenda: a mesma lista de
// `CartaoAula` da tela (mesmo padding e espaçamento), montada com uma aula
// fictícia e transformada em ossos. Cada card tem a altura do card real, então
// nada "pula" quando as aulas chegam.
//
// Segurança: só dados fictícios, nunca dados reais.

import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/design_system/components/esqueleto_cards.dart';
import '../../../core/state/estado_async.dart';
import 'cartao_aula.dart';

class EsqueletoMinhaAgenda extends StatelessWidget {
  const EsqueletoMinhaAgenda({super.key, this.quantidade = 4});

  final int quantidade;

  @override
  Widget build(BuildContext context) {
    return Esqueleto(
      rotulo: TextosEstado.carregando,
      child: Skeletonizer(
        effect: efeitoEsqueleto(context),
        // Mesmo padding e espaçamento da lista real (minha_agenda_screen).
        child: ListView(
          primary: false,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            for (var i = 0; i < quantidade; i++)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: CartaoAula(
                  horario: '00:00 - 00:00',
                  modalidade: 'Aula',
                  tipo: 'Grupo',
                  professor: 'Professor',
                  vagasOcupadas: 0,
                  vagasTotais: 0,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
