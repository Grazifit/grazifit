import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/auth/state/auth_controller.dart';
import '../tokens/cores_provisorias.dart';
import 'dialogo_confirmacao.dart';

/// Botão de logout. Pede confirmação, chama `POST /auth/logout` e encerra a
/// sessão; o guard de rotas (core/routing) leva para o login.
///
/// Pensado para o cabeçalho das telas raiz de cada papel.
class BotaoSair extends ConsumerWidget {
  const BotaoSair({super.key});

  Future<void> _confirmar(BuildContext context, WidgetRef ref) async {
    final sair = await mostrarDialogoConfirmacao(
      context,
      titulo: 'Sair da conta?',
      acao: 'Sair',
      destrutivo: true,
    );
    if (sair) {
      await ref.read(authControllerProvider.notifier).sair();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: 'Sair',
      icon: const Icon(Icons.logout, color: corInstitucional),
      onPressed: () => _confirmar(context, ref),
    );
  }
}
