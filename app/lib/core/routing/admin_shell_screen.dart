import 'package:flutter/material.dart';

import '../../features/inicio/screens/paginas_admin.dart';
import '../../features/inicio/screens/tela_inicio_admin.dart';
import '../../features/pessoas/screens/tela_usuarios_admin.dart';
import '../design_system/components/barra_navegacao_admin.dart';
import '../design_system/components/botao_sair.dart';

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
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
        index: _destino.index,
        children: [
          PaginaInicioAdmin(
            mostrarNavegacaoInferior: false,
            onNavegar: (destino) => _selecionar(_DestinoAdmin.values[destino.index]),
          ),
          PaginaUsuariosAdmin(
            mostrarNavegacaoInferior: false,
            onNavegar: (destino) => _selecionar(_DestinoAdmin.values[destino.index]),
          ),
          const PaginaAulasAdmin(),
          PaginaTreinosLivresAdmin(
            onNavegar: (indice) =>
                _selecionar(_DestinoAdmin.values[indice]),
          ),
        ],
      ),
          const Positioned(
            top: 0,
            right: 4,
            child: SafeArea(child: BotaoSair()),
          ),
        ],
      ),
      bottomNavigationBar: BarraNavegacaoAdmin(
        destinoAtual: _destino.index,
        onSelecionar: (i) => _selecionar(_DestinoAdmin.values[i]),
      ),
    );
  }

  void _selecionar(_DestinoAdmin destino) {
    setState(() => _destino = destino);
  }
}
