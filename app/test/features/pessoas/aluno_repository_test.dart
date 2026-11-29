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
  group('admin gerencia o aluno', () {
    const cadastro = {
      'id_aluno': 7,
      'nome': 'Ana Souza',
      'email': 'ana@exemplo.com',
      'telefone': '45999990000',
      'status': true,
      'cpf': '52998224725',
      'data_nascimento': '1995-03-20',
      'endereco': {
        'rua': 'Rua das Flores',
        'numero': '100',
        'bairro': 'Centro',
        'cidade': 'Cascavel',
        'uf': 'PR',
        'cep': '85800000',
        'pais': 'Brasil',
      },
    };

    test('buscar faz GET /aluno/<id> e le CPF, nascimento e endereco', () async {
      http.Request? enviada;
      final aluno = await repositorio(
        http.Response(jsonEncode(cadastro), 200),
        (request) => enviada = request,
      ).buscar(7);

      expect(enviada!.method, 'GET');
      expect(enviada!.url.path, '/aluno/7');
      expect(aluno.id, 7);
      expect(aluno.nome, 'Ana Souza');
      expect(aluno.cpf, '52998224725');
      expect(aluno.dataNascimento, '1995-03-20');
      expect(aluno.ativo, isTrue);
      expect(aluno.endereco, cadastro['endereco']);
    });

    test('buscar sem endereco devolve endereco nulo', () async {
      final aluno = await repositorio(
        http.Response(jsonEncode({...cadastro, 'endereco': null}), 200),
      ).buscar(7);

      expect(aluno.endereco, isNull);
    });

    test('buscar sem CPF -> RESPOSTA_INVALIDA', () async {
      final semCpf = Map<String, dynamic>.of(cadastro)..remove('cpf');
      await expectLater(
        repositorio(http.Response(jsonEncode(semCpf), 200)).buscar(7),
        throwsA(
          isA<ApiException>().having(
            (e) => e.codigo,
            'codigo',
            'RESPOSTA_INVALIDA',
          ),
        ),
      );
    });

    test('atualizar envia PATCH /aluno/<id> sem senha', () async {
      http.Request? enviada;
      await repositorio(
        http.Response(jsonEncode({'id_aluno': 7}), 200),
        (request) => enviada = request,
      ).atualizar(
        7,
        nome: 'Ana Souza',
        cpf: '11144477735',
        email: 'ana@exemplo.com',
        telefone: '(45) 99999-0000',
        dataNascimento: '1995-03-20',
        endereco: const {'rua': 'Rua Nova', 'cep': '85800000'},
      );

      expect(enviada!.method, 'PATCH');
      expect(enviada!.url.path, '/aluno/7');
      expect(jsonDecode(enviada!.body), {
        'nome': 'Ana Souza',
        'cpf': '11144477735',
        'email': 'ana@exemplo.com',
        'telefone': '(45) 99999-0000',
        'data_nascimento': '1995-03-20',
        'endereco': {'rua': 'Rua Nova', 'cep': '85800000'},
      });
    });

    test('atualizar sem endereco nao envia a chave endereco', () async {
      http.Request? enviada;
      await repositorio(
        http.Response('{}', 200),
        (request) => enviada = request,
      ).atualizar(
        7,
        nome: 'Ana Souza',
        cpf: '11144477735',
        email: 'ana@exemplo.com',
        telefone: '(45) 99999-0000',
        dataNascimento: '1995-03-20',
      );

      final corpo = jsonDecode(enviada!.body) as Map<String, dynamic>;
      expect(corpo.containsKey('endereco'), isFalse);
      expect(corpo.containsKey('senha'), isFalse);
    });

    test('atualizar com removerEndereco envia endereco null', () async {
      http.Request? enviada;
      await repositorio(
        http.Response('{}', 200),
        (request) => enviada = request,
      ).atualizar(
        7,
        nome: 'Ana Souza',
        cpf: '11144477735',
        email: 'ana@exemplo.com',
        telefone: '(45) 99999-0000',
        dataNascimento: '1995-03-20',
        removerEndereco: true,
      );

      final corpo = jsonDecode(enviada!.body) as Map<String, dynamic>;
      expect(corpo.containsKey('endereco'), isTrue);
      expect(corpo['endereco'], isNull);
    });

    for (final codigo in const [
      'CPF_INVALIDO',
      'CPF_EM_USO',
      'EMAIL_EM_USO',
      'DATA_NASCIMENTO_INVALIDA',
    ]) {
      test('atualizar com $codigo sobe ApiException com o codigo', () async {
        await expectLater(
          repositorio(
            http.Response(jsonEncode({'codigo': codigo, 'mensagem': 'x'}), 409),
          ).atualizar(
            7,
            nome: 'Ana',
            cpf: '11144477735',
            email: 'ana@exemplo.com',
            telefone: '(45) 99999-0000',
            dataNascimento: '1995-03-20',
          ),
          throwsA(isA<ApiException>().having((e) => e.codigo, 'codigo', codigo)),
        );
      });
    }

    for (final ativo in [false, true]) {
      test('alterarStatus($ativo) envia PATCH /aluno/<id>/status', () async {
        http.Request? enviada;
        await repositorio(
          http.Response('', 204),
          (request) => enviada = request,
        ).alterarStatus(7, ativo: ativo);

        expect(enviada!.method, 'PATCH');
        expect(enviada!.url.path, '/aluno/7/status');
        expect(jsonDecode(enviada!.body), {'status': ativo});
      });
    }

    test('excluir envia DELETE /aluno/<id>', () async {
      http.Request? enviada;
      await repositorio(
        http.Response('', 204),
        (request) => enviada = request,
      ).excluir(7);

      expect(enviada!.method, 'DELETE');
      expect(enviada!.url.path, '/aluno/7');
    });

    test('excluir com historico sobe REGISTRO_EM_USO', () async {
      await expectLater(
        repositorio(
          http.Response(
            jsonEncode({'codigo': 'REGISTRO_EM_USO', 'mensagem': 'x'}),
            409,
          ),
        ).excluir(7),
        throwsA(
          isA<ApiException>()
              .having((e) => e.codigo, 'codigo', 'REGISTRO_EM_USO')
              .having((e) => e.statusCode, 'statusCode', 409),
        ),
      );
    });

    test('redefinirSenha envia so a senha e aceita 204 sem corpo', () async {
      http.Request? enviada;
      await repositorio(
        http.Response('', 204),
        (request) => enviada = request,
      ).redefinirSenha(7, 'Novasenha1#');

      expect(enviada!.method, 'PATCH');
      expect(enviada!.url.path, '/aluno/7/senha');
      expect(jsonDecode(enviada!.body), {'senha': 'Novasenha1#'});
    });
  });
}
