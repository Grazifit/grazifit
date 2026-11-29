import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/utils/formatadores.dart';

void main() {
  group('Formatadores.telefone', () {
    test('11 dígitos viram (XX) XXXXX-XXXX', () {
      expect(Formatadores.telefone('11987650200'), '(11) 98765-0200');
    });

    test('10 dígitos viram (XX) XXXX-XXXX', () {
      expect(Formatadores.telefone('1134567890'), '(11) 3456-7890');
    });

    test('já formatado não muda', () {
      expect(Formatadores.telefone('(11) 98765-0200'), '(11) 98765-0200');
    });

    test('tamanho inesperado volta como veio', () {
      expect(Formatadores.telefone('123'), '123');
      expect(Formatadores.telefone('119876502001'), '119876502001');
      expect(Formatadores.telefone(''), '');
    });
  });

  group('Formatadores.cpf', () {
    test('11 dígitos viram XXX.XXX.XXX-XX', () {
      expect(Formatadores.cpf('98700001260'), '987.000.012-60');
    });

    test('já formatado não muda', () {
      expect(Formatadores.cpf('987.000.012-60'), '987.000.012-60');
    });

    test('tamanho inesperado volta como veio', () {
      expect(Formatadores.cpf('12345'), '12345');
      expect(Formatadores.cpf('987000012601'), '987000012601');
      expect(Formatadores.cpf('—'), '—');
    });
  });
}
