import 'package:shared/dtos/auth_dto.dart';

import 'auth_repository.dart';
import 'criptografia.dart';
import 'token_service.dart';
import 'validacoes.dart';

class CredenciaisInvalidas implements Exception {
  const CredenciaisInvalidas();
}

class AuthService {
  final AuthRepository _repository;
  final SenhaHasher _senhaHasher;
  final TokenService _tokens;
  final String _hashFicticio;

  AuthService(this._repository, SenhaHasher senhaHasher, this._tokens)
    : _senhaHasher = senhaHasher,
      _hashFicticio = senhaHasher.gerarHash('senha-ficticia');

  Future<LoginResponseDto> login(LoginRequestDto entrada) async {
    final email = entrada.email.trim().toLowerCase();
    if (!Validacoes.emailValido(email)) {
      throw const CredenciaisInvalidas();
    }

    final contas = await _repository.buscarPorEmail(email);
    final conta = contas.length == 1 ? contas.single : null;
    final hash = conta?.senhaHash ?? _hashFicticio;
    final senhaCorreta = _senhaHasher.verificar(
      senha: entrada.senha,
      hashArmazenado: hash,
    );
    if (conta == null || !conta.ativa || !senhaCorreta) {
      throw const CredenciaisInvalidas();
    }

    final token = _tokens.emitir(conta.identidade);
    var primeiroAcesso = false;
    try {
      primeiroAcesso = await _repository.registrarSessao(
        token,
        conta.identidade,
        senhaHashEsperada: conta.senhaHash,
      );
    } on CredencialAlterada {
      throw const CredenciaisInvalidas();
    }
    try {
      await _repository.limparSessoesExpiradas();
    } catch (_) {
      // Limpeza e manutencao; a sessao atual ja foi persistida.
    }

    return LoginResponseDto(
      accessToken: token.token,
      expiresIn: TokenService.validade.inSeconds,
      id: conta.identidade.id,
      papel: conta.identidade.papel.name,
      nome: conta.nome,
      primeiroAcesso: primeiroAcesso,
    );
  }

  Future<bool> logout(TokenValidado token) => _repository.revogarSessao(token);
}
