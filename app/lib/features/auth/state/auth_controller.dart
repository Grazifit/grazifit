import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/dtos/auth_dto.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../data/auth_repository.dart';
import 'auth_state.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => HttpAuthRepository(ref.watch(apiClientProvider)),
);

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  Future<LoginResponseDto?> login(String email, String senha) async {
    if (state.status == AuthStatus.autenticando) {
      return null;
    }

    state = const AuthState(status: AuthStatus.autenticando);
    try {
      final sessao = await ref
          .read(authRepositoryProvider)
          .login(email: email, senha: senha);
      state = AuthState(status: AuthStatus.autenticado, sessao: sessao);
      return sessao;
    } on ApiException catch (erro) {
      state = AuthState(
        status: erro.statusCode == 401
            ? AuthStatus.credenciaisInvalidas
            : AuthStatus.falha,
        erro: erro.codigoErro == null ? null : mensagemDoErro(erro),
      );
      return null;
    } on Object {
      state = const AuthState(status: AuthStatus.falha);
      return null;
    }
  }

  /// `POST /auth/logout`. A sessão local é encerrada mesmo que a chamada
  /// falhe (token expirado, sem rede): o usuário pediu para sair.
  Future<void> sair() async {
    try {
      await ref.read(apiClientProvider).post('/auth/logout', const {});
    } on ApiException {
      // Ignorado de propósito, ver acima.
    }
    encerrarSessao();
  }

  void concluirBoasVindas() {
    final sessao = state.sessao;
    if (state.status != AuthStatus.autenticado || sessao?.papel != 'aluno') {
      return;
    }
    state = AuthState(
      status: state.status,
      sessao: sessao,
      boasVindasConcluidas: true,
    );
  }

  /// Limpa a sessão local. O guard de rotas leva para o login.
  void encerrarSessao() => state = const AuthState();
}
