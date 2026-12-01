import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../dev/menu_dev_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/state/auth_controller.dart';
import '../../features/auth/state/auth_state.dart';
import '../../features/inicio/screens/paginas_admin.dart';
import '../../features/pessoas/screens/boas_vindas_alunos.dart';
import '../data/repositorios.dart';
import 'admin_shell_screen.dart';
import 'aluno_shell_screen.dart';
import 'professor_shell_screen.dart';
import 'rotas.dart';

class _SessaoListenable extends ChangeNotifier {
  void avisar() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final aviso = _SessaoListenable();
  ref.listen<AuthState>(authControllerProvider, (_, _) => aviso.avisar());
  ref.onDispose(aviso.dispose);

  final router = GoRouter(
    initialLocation: Rotas.login,
    refreshListenable: aviso,
    // Sem sessão só existe o login. Com sessão, cada papel só entra no
    // próprio prefixo. O backend continua sendo a autoridade do RBAC.
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final local = state.matchedLocation;
      final sessao = auth.status == AuthStatus.autenticado ? auth.sessao : null;

      // Catálogo de telas: acessível sem login, só em modo debug.
      if (local == Rotas.dev && kDebugMode) return null;

      if (sessao == null) {
        if (local == Rotas.login) return null;
        if (local == Rotas.cronogramasAdmin) {
          return Uri(
            path: Rotas.login,
            queryParameters: {'destino': local},
          ).toString();
        }
        return Rotas.login;
      }

      final inicio = Rotas.inicioDe(sessao.papel);
      if (inicio == null) return Rotas.login;

      // Primeiro acesso do aluno: boas-vindas antes da Agenda. Depende do
      // `primeiro_acesso` do login; no login seguinte ele vem falso.
      if (sessao.papel == 'aluno' &&
          sessao.primeiroAcesso &&
          !auth.boasVindasConcluidas) {
        return local == Rotas.boasVindasAluno ? null : Rotas.boasVindasAluno;
      }
      if (inicio == Rotas.admin) {
        if (local == Rotas.cronogramasAdmin) return null;
        if (local == Rotas.login &&
            state.uri.queryParameters['destino'] == Rotas.cronogramasAdmin) {
          return Rotas.cronogramasAdmin;
        }
      }
      return local == inicio ? null : inicio;
    },
    routes: [
      GoRoute(path: Rotas.login, builder: (_, _) => const LoginScreen()),
      GoRoute(path: Rotas.aluno, builder: (_, _) => const AlunoShellScreen()),
      GoRoute(
        path: Rotas.boasVindasAluno,
        builder: (_, _) {
          final sessao = ref.read(authControllerProvider).sessao;
          return TelaBoasVindasAluno(
            nomeAluno: sessao?.nome ?? '',
            repository: Repositorios.perfil,
            aoConcluir: ref
                .read(authControllerProvider.notifier)
                .concluirBoasVindas,
          );
        },
      ),
      GoRoute(
        path: Rotas.professor,
        builder: (_, _) => const ProfessorShellScreen(),
      ),
      GoRoute(
        path: Rotas.admin,
        builder: (_, _) => const AdminShellScreen(),
        routes: [
          GoRoute(
            path: 'cronogramas',
            builder: (_, _) => const PaginaCronogramasAdmin(),
          ),
        ],
      ),
      GoRoute(path: Rotas.dev, builder: (_, _) => const MenuDevScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
