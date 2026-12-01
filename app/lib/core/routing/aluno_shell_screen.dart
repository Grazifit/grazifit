import 'package:flutter/material.dart';

import '../../features/agendamentos/screens/tela_agenda_aluno.dart';
import '../../features/avaliacoes/screens/tela_evolucao_aluno.dart';
import '../../features/pessoas/screens/tela_perfil_aluno.dart';
import '../../features/treinos/screens/tela_treino_aluno.dart';
import '../design_system/components/barra_abas_animada.dart';
import '../design_system/components/barra_navegacao_admin.dart';
import 'navegacao_abas.dart';

enum _DestinoAluno { agenda, treinos, evolucao, perfil }

class AlunoShellScreen extends StatefulWidget {
  const AlunoShellScreen({super.key});

  @override
  State<AlunoShellScreen> createState() => _AlunoShellScreenState();
}

class _AlunoShellScreenState extends State<AlunoShellScreen> {
  final _navegadorAgenda = GlobalKey<NavigatorState>();
  _DestinoAluno _destino = _DestinoAluno.agenda;

  void _selecionar(_DestinoAluno destino) {
    if (_destino == _DestinoAluno.agenda) _voltarNaAgenda();
    if (_destino == destino) return;
    setState(() => _destino = destino);
  }

  void _voltarNaAgenda() {
    final navegador = _navegadorAgenda.currentState;
    if (navegador != null && navegador.canPop()) navegador.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _destino == _DestinoAluno.agenda,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _destino != _DestinoAluno.agenda) {
          _selecionar(_DestinoAluno.agenda);
        }
      },
      child: NavegacaoAbas(
        indiceAtual: _destino.index,
        totalAbas: _DestinoAluno.values.length,
        pagina: (indice) => _pagina(_DestinoAluno.values[indice]),
        barraInferior: BarraAbasAnimada(
          indiceAtual: _destino.index,
          destinos: const [
            (Icons.calendar_today, 'Agenda'),
            (Icons.fitness_center, 'Treinos'),
            (Icons.trending_up, 'Evolução'),
            (Icons.person, 'Perfil'),
          ],
          onSelecionar: (indice) => _selecionar(_DestinoAluno.values[indice]),
          cor: BarraNavegacaoAdmin.cor,
        ),
      ),
    );
  }

  Widget _pagina(_DestinoAluno destino) => switch (destino) {
    // A Agenda e os agendamentos usam a mesma barra durante a navegação.
    _DestinoAluno.agenda => NavigatorPopHandler(
      enabled: _destino == _DestinoAluno.agenda,
      onPopWithResult: (_) {
        if (_destino == _DestinoAluno.agenda) _voltarNaAgenda();
      },
      child: HeroControllerScope.none(
        child: Navigator(
          key: _navegadorAgenda,
          initialRoute: '/',
          onGenerateRoute: (settings) => MaterialPageRoute<void>(
            settings: settings,
            builder: (_) =>
                const TelaAgendaAluno(mostrarNavegacaoInferior: false),
          ),
        ),
      ),
    ),
    _DestinoAluno.treinos => const TelaTreinosAluno(
      mostrarNavegacaoInferior: false,
    ),
    _DestinoAluno.evolucao => const TelaEvolucaoAluno(
      mostrarNavegacaoInferior: false,
    ),
    _DestinoAluno.perfil => const TelaPerfilAluno(
      mostrarNavegacaoInferior: false,
    ),
  };
}
