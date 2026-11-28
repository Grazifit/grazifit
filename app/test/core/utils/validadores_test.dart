import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/utils/validadores.dart';

void main() {
  group('Validadores.senha usa a regra unica de shared', () {
    test('aceita 8 a 12 caracteres com maiuscula e especial', () {
      expect(Validadores.senha('Senha#12'), isNull);
      expect(Validadores.senha('Senhaboa12#x'), isNull);
    });

    test('recusa sem letra maiuscula', () {
      expect(
        Validadores.senha('senhaboa1#'),
        'Senha deve ter ao menos 1 letra maiúscula.',
      );
    });

    test('recusa sem caractere especial', () {
      expect(
        Validadores.senha('Senhaboa12'),
        'Senha deve ter ao menos 1 caractere especial.',
      );
    });

    test('recusa 7 e 13 caracteres', () {
      expect(Validadores.senha('Senha#1'), 'Senha deve ter de 8 a 12 caracteres.');
      expect(
        Validadores.senha('Senhaboa123#x'),
        'Senha deve ter de 8 a 12 caracteres.',
      );
    });

    test('recusa vazia ou nula', () {
      expect(Validadores.senha(''), 'Senha deve ter de 8 a 12 caracteres.');
      expect(Validadores.senha(null), 'Senha deve ter de 8 a 12 caracteres.');
    });

    test('texto de ajuda descreve a regra completa', () {
      expect(
        Validadores.textoRegraSenha,
        'De 8 a 12 caracteres, 1 maiúscula e 1 caractere especial',
      );
    });
  });
}
