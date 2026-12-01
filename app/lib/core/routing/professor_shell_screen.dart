import 'package:flutter/material.dart';

import '../../features/aulas/screens/minha_agenda_screen.dart';
import '../../features/pessoas/screens/perfil_professor_screen.dart';
import '../../features/treinos/screens/pagina_treinos_professor.dart';
import '../../features/vinculos/screens/meus_alunos_screen.dart';
import '../design_system/components/barra_abas_animada.dart';
import '../design_system/tokens/cores_provisorias.dart';
import 'navegacao_abas.dart';

class ProfessorShellScreen extends StatefulWidget {
  const ProfessorShellScreen({super.key});

  @override
  State<ProfessorShellScreen> createState() => _ProfessorShellScreenState();
}

class _ProfessorShellScreenState extends State<ProfessorShellScreen> {
  int _indiceAtual = 0;

  @override
  Widget build(BuildContext context) {
    const destinos = [
      (Icons.calendar_month_outlined, 'Agenda'),
      (Icons.groups_outlined, 'Alunos'),
      (Icons.fitness_center_outlined, 'Treinos'),
      (Icons.person_outline, 'Perfil'),
    ];
    return NavegacaoAbas(
      indiceAtual: _indiceAtual,
      totalAbas: destinos.length,
      pagina: (indice) => switch (indice) {
        0 => const MinhaAgendaScreen(mostrarNavegacaoInferior: false),
        1 => const MeusAlunosScreen(mostrarNavegacaoInferior: false),
        2 => const PaginaTreinosProfessor(),
        _ => const PerfilProfessorScreen(mostrarNavegacaoInferior: false),
      },
      barraInferior: BarraAbasAnimada(
        indiceAtual: _indiceAtual,
        destinos: destinos,
        onSelecionar: (indice) {
          if (_indiceAtual != indice) setState(() => _indiceAtual = indice);
        },
        cor: corInstitucional,
      ),
    );
  }
}
