import 'dart:convert';

import 'package:grazifit_backend/shared/middleware/error_handler.dart';
import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

Future<Response> _roteiaQueLanca(Object erro) {
  final handler = const Pipeline()
      .addMiddleware(errorHandler())
      .addHandler((_) => throw erro);
  return Future.sync(
    () => handler(Request('POST', Uri.parse('http://localhost/teste'))),
  );
}

void main() {
  test('EnderecoInvalido vira 400 com codigo, mensagem e campo', () async {
    final resposta = await _roteiaQueLanca(
      const EnderecoInvalido(
        CodigoErro.campoInvalido,
        'endereco.cep',
        'CEP em formato inválido.',
      ),
    );

    expect(resposta.statusCode, 400);
    final json =
        jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
    expect(json, {
      'codigo': 'CAMPO_INVALIDO',
      'mensagem': 'CEP em formato inválido.',
      'campo': 'endereco.cep',
    });
  });

  test(
    'campo CAMPO_OBRIGATORIO de endereco sai com o caminho completo',
    () async {
      final resposta = await _roteiaQueLanca(
        const EnderecoInvalido(
          CodigoErro.campoObrigatorio,
          'endereco.rua',
          'Campo obrigatório ausente.',
        ),
      );

      expect(resposta.statusCode, 400);
      final json =
          jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
      expect(json['codigo'], 'CAMPO_OBRIGATORIO');
      expect(json['campo'], 'endereco.rua');
    },
  );

  test('erro sem campo continua sem a chave campo', () async {
    final resposta = await _roteiaQueLanca(StateError('falha simulada'));

    expect(resposta.statusCode, 500);
    final json =
        jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
    expect(json.containsKey('campo'), isFalse);
    expect(json['codigo'], 'ERRO_INTERNO');
  });
}
