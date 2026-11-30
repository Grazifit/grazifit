import 'package:flutter/material.dart';

import '../../features/inicio/screens/paginas_admin.dart';
import '../design_system/components/botao_sair.dart';
import 'navegacao_abas.dart';

enum _DestinoAdmin { inicio, pessoas, aulas, treinos }

/// Casca de navegação visual do Admin: Início, Pessoas, Aulas e Treinos.
class AdminShellScreen extends StatefulWidget {
  const AdminShellScreen({super.key});

  @override
  State<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends State<AdminShellScreen> {
  _DestinoAdmin _destino = _DestinoAdmin.inicio;

  @override
  Widget build(BuildContext context) {
    return NavegacaoAbas(
      indiceAtual: _destino.index,
      destinos: const [
        (Icons.home_outlined, 'Início'),
        (Icons.people_outline, 'Pessoas'),
        (Icons.directions_run, 'Aulas'),
        (Icons.fitness_center, 'Treinos'),
      ],
      pagina: (indice) => _pagina(_DestinoAdmin.values[indice]),
      onSelecionar: (indice) => _selecionar(_DestinoAdmin.values[indice]),
      corBarra: const Color(0xFF005B50),
      sobreposicao: const Positioned(
        top: 0,
        right: 4,
        child: SafeArea(child: BotaoSair()),
      ),
    );
  }

  Widget _pagina(_DestinoAdmin aba) => switch (aba) {
    _DestinoAdmin.inicio => PaginaInicioAdmin(
      mostrarNavegacaoInferior: false,
      onNavegar: (destino) => _selecionar(_DestinoAdmin.values[destino.index]),
    ),
    _DestinoAdmin.pessoas => PaginaUsuariosAdmin(
      mostrarNavegacaoInferior: false,
      onNavegar: (destino) => _selecionar(_DestinoAdmin.values[destino.index]),
    ),
    _DestinoAdmin.aulas => const PaginaAulasAdmin(),
    _DestinoAdmin.treinos => const PaginaTreinosLivresAdmin(),
  };

  void _selecionar(_DestinoAdmin destino) {
    if (_destino == destino) return;
    setState(() => _destino = destino);
  }
}
