import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/pessoas/data/aluno_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared/dtos/aluno_criacao_dto.dart';

void main() {
  const aluno = AlunoCriacaoDto(
    cpf: '52998224725',
    senha: 'senhaboa1',
    nome: 'Bruno Novo',
    telefone: '(45) 99999-0000',
    email: 'bruno@exemplo.com',
    dataNascimento: '1995-03-20',
  );

  AlunoRepository repositorio(
    http.Response resposta, [
    void Function(http.Request)? aoEnviar,
  ]) => AlunoRepository(
    ApiClient(
      baseUrl: 'http://api.teste',
      client: MockClient((request) async {
        aoEnviar?.call(request);
        return resposta;
      }),
    ),
  );

  test('criar envia POST /aluno com o DTO e devolve o id_aluno', () async {
    http.Request? enviada;
    final id = await repositorio(
      http.Response(jsonEncode({'id_aluno': 42, 'nome': 'Bruno Novo'}), 201),
      (request) => enviada = request,
    ).criar(aluno);

    expect(id, 42);
    expect(enviada!.method, 'POST');
    expect(enviada!.url.path, '/aluno');
    expect(jsonDecode(enviada!.body), aluno.toJson());
  });

  test('erro do backend sobe como ApiException com codigo e campo', () async {
    await expectLater(
      repositorio(
        http.Response(
          jsonEncode({
            'codigo': 'CAMPO_INVALIDO',
            'mensagem': 'x',
            'campo': 'endereco.cep',
          }),
          400,
        ),
      ).criar(aluno),
      throwsA(
        isA<ApiException>()
            .having((e) => e.codigo, 'codigo', 'CAMPO_INVALIDO')
            .having((e) => e.campo, 'campo', 'endereco.cep'),
      ),
    );
  });

  test('resposta sem id_aluno -> RESPOSTA_INVALIDA', () async {
    await expectLater(
      repositorio(http.Response('{}', 201)).criar(aluno),
      throwsA(
        isA<ApiException>().having(
          (e) => e.codigo,
          'codigo',
          'RESPOSTA_INVALIDA',
        ),
      ),
    );
  });
}
