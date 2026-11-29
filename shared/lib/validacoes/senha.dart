// Regra única de senha de aluno, professor e admin, usada pelo backend e pelo
// app. Não importa nada e não guarda nem expõe a senha: o retorno é só o
// motivo da recusa.

/// Motivo da recusa. Código fixo, sem eco da senha.
enum MotivoSenhaInvalida {
  tamanho('SENHA_TAMANHO', 'Senha deve ter de 8 a 12 caracteres.'),
  semMaiuscula(
    'SENHA_SEM_MAIUSCULA',
    'Senha deve ter ao menos 1 letra maiúscula.',
  ),
  semCaractereEspecial(
    'SENHA_SEM_CARACTERE_ESPECIAL',
    'Senha deve ter ao menos 1 caractere especial.',
  );

  const MotivoSenhaInvalida(this.codigo, this.mensagem);

  final String codigo;

  /// Texto em português para a tela ou para a resposta de erro.
  final String mensagem;
}

abstract final class RegraSenha {
  static const int tamanhoMinimo = 8;
  static const int tamanhoMaximo = 12;

  static final RegExp _maiuscula = RegExp(r'[A-Z]');
  static final RegExp _especial = RegExp(
    r'''[!@#$%^&*(),.?":{}|<>_\-+=/\\\[\];~`]''',
  );

  /// Primeiro motivo de recusa, ou `null` se a senha vale.
  /// O tamanho é medido em `String.length`, como no backend e no app.
  static MotivoSenhaInvalida? validar(String senha) {
    if (senha.length < tamanhoMinimo || senha.length > tamanhoMaximo) {
      return MotivoSenhaInvalida.tamanho;
    }
    if (!_maiuscula.hasMatch(senha)) return MotivoSenhaInvalida.semMaiuscula;
    if (!_especial.hasMatch(senha)) {
      return MotivoSenhaInvalida.semCaractereEspecial;
    }
    return null;
  }
}
