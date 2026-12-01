import 'package:shared/erros/codigo_erro.dart';

/// Regra de vinculo recusada. O status HTTP sai de `statusHttp(codigo)`.
class VinculoException implements Exception {
  const VinculoException(this.codigo, {this.campo});
  final CodigoErro codigo;
  final String? campo;
}
