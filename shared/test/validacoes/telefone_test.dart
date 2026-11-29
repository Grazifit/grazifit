import 'package:shared/validacoes/telefone.dart';
import 'package:test/test.dart';

void main() {
  for (final telefone in const ['11999998888', '1133334444', '(11) 99999-8888']) {
    test('"$telefone" aceito (10 ou 11 digitos)', () {
      expect(RegraTelefone.valido(telefone), isTrue);
    });
  }

  for (final telefone in const ['abc', '119999988', '119999988887', '']) {
    test('"$telefone" recusado (fora de 10 a 11 digitos)', () {
      expect(RegraTelefone.valido(telefone), isFalse);
    });
  }

  test('campo vazio e recusado', () {
    expect(RegraTelefone.valido(''), isFalse);
  });
}
