import 'package:shared/validacoes/senha.dart';
import 'package:test/test.dart';

void main() {
  group('RegraSenha.validar', () {
    test('aceita 8 a 12 caracteres com maiuscula e especial', () {
      expect(RegraSenha.validar('Senha#12'), isNull, reason: '8 caracteres');
      expect(RegraSenha.validar('Senhaboa1#'), isNull);
      expect(RegraSenha.validar('Senhaboa12#x'), isNull, reason: '12 caracteres');
    });

    test('recusa sem letra maiuscula', () {
      expect(
        RegraSenha.validar('senhaboa1#'),
        MotivoSenhaInvalida.semMaiuscula,
      );
    });

    test('recusa sem caractere especial', () {
      expect(
        RegraSenha.validar('Senhaboa12'),
        MotivoSenhaInvalida.semCaractereEspecial,
      );
    });

    test('espaco nao conta como caractere especial', () {
      expect(
        RegraSenha.validar('Senhaboa 12'),
        MotivoSenhaInvalida.semCaractereEspecial,
      );
    });

    test('recusa 7 e 13 caracteres', () {
      expect(RegraSenha.validar('Senha#1'), MotivoSenhaInvalida.tamanho);
      expect(
        RegraSenha.validar('Senhaboa123#x'),
        MotivoSenhaInvalida.tamanho,
      );
    });

    test('recusa vazia', () {
      expect(RegraSenha.validar(''), MotivoSenhaInvalida.tamanho);
    });

    test('o motivo traz codigo fixo e mensagem sem a senha', () {
      const senha = 'senhaboa1#';
      final motivo = RegraSenha.validar(senha)!;

      expect(motivo.codigo, 'SENHA_SEM_MAIUSCULA');
      expect(motivo.mensagem, isNot(contains(senha)));
      expect(motivo.mensagem, isNot(contains('senhaboa1')));
    });
  });
}
