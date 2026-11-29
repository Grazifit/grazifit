import 'package:grazifit_backend/features/auth/validacoes.dart';
import 'package:test/test.dart';

void main() {
  group('Validacoes.emailValido', () {
    for (final email in const [
      '..@a.com',
      'a..b@a.com',
      '.a@a.com',
      'a.@a.com',
      'a@.com',
      'a@a..com',
      'a@a.c',
      'sem-arroba',
    ]) {
      test('recusa "$email"', () {
        expect(Validacoes.emailValido(email), isFalse);
      });
    }

    for (final email in const [
      'usuario@dominio.com.br',
      'a@a.com',
      'a.b+c@dominio-x.com',
      'Maria_1@exemplo.com.br',
    ]) {
      test('aceita "$email"', () {
        expect(Validacoes.emailValido(email), isTrue);
      });
    }
  });
}
