/// Contrato HTTP da jornada F-01. Nao contem senha_hash nem dados clinicos.
class LoginRequestDto {
  final String email;
  final String senha;

  const LoginRequestDto({required this.email, required this.senha});

  factory LoginRequestDto.fromJson(Map<String, dynamic> json) {
    final email = json['email'];
    final senha = json['senha'];
    if (email is! String ||
        email.trim().isEmpty ||
        senha is! String ||
        senha.isEmpty) {
      throw const FormatException('email e senha sao obrigatorios');
    }
    return LoginRequestDto(email: email, senha: senha);
  }
}

class LoginResponseDto {
  final String accessToken;
  final int expiresIn;
  final int id;
  final String papel;
  final String nome;

  /// Verdadeiro so no primeiro login de um aluno (`data_ultimo_acesso` era nula).
  final bool primeiroAcesso;

  const LoginResponseDto({
    required this.accessToken,
    required this.expiresIn,
    required this.id,
    required this.papel,
    required this.nome,
    this.primeiroAcesso = false,
  });

  factory LoginResponseDto.fromJson(Map<String, dynamic> json) {
    final accessToken = json['access_token'];
    final tokenType = json['token_type'];
    final expiresIn = json['expires_in'];
    final usuario = json['usuario'];
    // Ausente em respostas anteriores: tratado como falso.
    final primeiroAcesso = json['primeiro_acesso'] ?? false;

    if (accessToken is! String ||
        tokenType != 'Bearer' ||
        expiresIn is! int ||
        usuario is! Map<String, dynamic> ||
        primeiroAcesso is! bool) {
      throw const FormatException('Resposta de login invalida');
    }

    final id = usuario['id'];
    final papel = usuario['papel'];
    final nome = usuario['nome'];
    if (id is! int || papel is! String || nome is! String) {
      throw const FormatException('Usuario da resposta de login invalido');
    }

    return LoginResponseDto(
      accessToken: accessToken,
      expiresIn: expiresIn,
      id: id,
      papel: papel,
      nome: nome,
      primeiroAcesso: primeiroAcesso,
    );
  }

  Map<String, Object> toJson() => {
    'access_token': accessToken,
    'token_type': 'Bearer',
    'expires_in': expiresIn,
    'usuario': {'id': id, 'papel': papel, 'nome': nome},
    'primeiro_acesso': primeiroAcesso,
  };
}
