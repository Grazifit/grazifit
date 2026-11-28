import 'package:shared/erros/codigo_erro.dart';

/// Falhas de regra de treino. Permissao negada usa `AcessoNegado`.
sealed class TreinoException implements Exception {
  final CodigoErro codigo;

  /// Campo culpado, em snake_case, como o cliente o enviou.
  final String? campo;

  const TreinoException(this.codigo, {this.campo});

  @override
  String toString() => 'TreinoException(${codigo.valor}, campo: $campo)';
}

/// Dado rejeitado **antes** de chegar ao banco. Vira HTTP 400.
final class TreinoValidationException extends TreinoException {
  const TreinoValidationException(super.codigo, {super.campo});
}

/// Treino que nao existe. Vira HTTP 404.
final class TreinoNotFoundException extends TreinoException {
  const TreinoNotFoundException() : super(CodigoErro.registroNaoEncontrado);
}
