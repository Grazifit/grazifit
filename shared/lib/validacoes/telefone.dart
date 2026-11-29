// Regra de telefone do cadastro, usada pelo backend. Não importa nada e não
// guarda o número: o retorno é só se ele vale.

abstract final class RegraTelefone {
  static const int digitosMinimos = 10;
  static const int digitosMaximos = 11;

  /// Vale se, sem os não numéricos, tiver de 10 a 11 dígitos (DDD + número).
  static bool valido(String telefone) {
    final digitos = telefone.replaceAll(RegExp(r'\D'), '');
    return digitos.length >= digitosMinimos &&
        digitos.length <= digitosMaximos;
  }
}
