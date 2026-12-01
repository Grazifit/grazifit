// app/lib/features/inicio/widgets/esqueleto_inicio_admin.dart
//
// Skeleton específico do Início do admin. A tela monta o
// painel real (cabeçalho, data, indicadores e cards de aula) com os dados
// FICTÍCIOS abaixo, e o `Skeletonizer` troca textos e números por ossos. Assim
// o skeleton tem as mesmas alturas do painel final. Nenhum dado real
// passa por aqui.

import 'package:flutter/widgets.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/design_system/components/esqueleto_cards.dart';
import '../data/inicio_admin_data.dart';

/// Painel fictício, só para dar forma ao skeleton.
const inicioAdminFicticio = InicioAdminData(
  dataLegivel: 'Dia da semana, 00 de mês',
  aulasHoje: 0,
  ocupacaoPercentual: 0,
  pessoasInativas: 0,
  aulas: [
    AulaAdminData(
      horarioInicio: '00:00',
      horarioFim: '00:00',
      modalidade: 'Modalidade',
      formato: 'Formato',
      professor: 'Nome do professor',
      vagasOcupadas: 0,
      vagasTotais: 0,
    ),
    AulaAdminData(
      horarioInicio: '00:00',
      horarioFim: '00:00',
      modalidade: 'Modalidade',
      formato: 'Formato',
      professor: 'Nome do professor',
      vagasOcupadas: 0,
      vagasTotais: 0,
    ),
    AulaAdminData(
      horarioInicio: '00:00',
      horarioFim: '00:00',
      modalidade: 'Modalidade',
      formato: 'Formato',
      professor: 'Nome do professor',
      vagasOcupadas: 0,
      vagasTotais: 0,
    ),
  ],
);

/// Skeleton do painel de Início do admin.
class EsqueletoInicioAdmin extends StatelessWidget {
  const EsqueletoInicioAdmin({super.key, required this.construir, this.rotulo});

  /// Monta o mesmo painel da tela, com os dados recebidos.
  final Widget Function(InicioAdminData dados) construir;

  /// Texto lido pelo leitor de tela.
  final String? rotulo;

  @override
  Widget build(BuildContext context) {
    return Esqueleto(
      rotulo: rotulo,
      child: Skeletonizer(
        effect: efeitoEsqueleto(context),
        child: construir(inicioAdminFicticio),
      ),
    );
  }
}
