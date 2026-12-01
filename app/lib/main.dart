import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/data/repositorios.dart';
import 'core/design_system/components/transicao_tela.dart';
import 'core/network/api_client.dart';
import 'core/routing/app_router.dart';
import 'features/auth/state/auth_controller.dart';

void main() {
  runApp(const ProviderScope(child: GraziFitApp()));
}

class GraziFitApp extends ConsumerStatefulWidget {
  const GraziFitApp({super.key});

  @override
  ConsumerState<GraziFitApp> createState() => _GraziFitAppState();
}

class _GraziFitAppState extends ConsumerState<GraziFitApp> {
  @override
  void initState() {
    super.initState();
    // Liga os repositórios das telas ao ApiClient (token da sessão).
    Repositorios.inicializar(
      ref.read(apiClientProvider),
      idUsuario: () => ref.read(authControllerProvider).sessao?.id,
      aoSair: () => ref.read(authControllerProvider.notifier).encerrarSessao(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'GraziFit',
      debugShowCheckedModeBanner: false,
      // Só a transição global de telas. O resto do tema fica no
      // padrão do Material, igual a quando o app não tinha `theme`.
      theme: ThemeData(pageTransitionsTheme: temaTransicaoTelas),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: ref.watch(routerProvider),
    );
  }
}
