import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/pessoas/data/perfil_repository_http.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  PerfilRepositoryHttp repositorio(
    http.Response resposta, [
    void Function(http.Request)? aoEnviar,
  ]) => PerfilRepositoryHttp(
    ApiClient(
      baseUrl: 'http://api.teste',
      client: MockClient((request) async {
        aoEnviar?.call(request);
        return resposta;
      }),
    ),
    () => 7,
    () {},
  );

  test('buscarPerfil traz CPF e nascimento em dd/MM/aaaa', () async {
    final perfil = await repositorio(
      http.Response(
        jsonEncode({
          'id_aluno': 7,
          'nome': 'Ana Beatriz Ramos',
          'email': 'ana.ramos@exemplo.com',
          'telefone': '45990000000',
          'status': true,
          'cpf': '52998224725',
          'data_nascimento': '1996-07-14',
          'restricao_medica': null,
          'observacao_saude': null,
        }),
        200,
      ),
    ).buscarPerfil();

    expect(perfil.cpf, '52998224725');
    expect(perfil.nascimento, '14/07/1996');
  });

  test('buscarPerfil traz desde em dd/MM/aaaa a partir de data_cadastro', () async {
    final perfil = await repositorio(
      http.Response(
        jsonEncode({
          'nome': 'Ana Beatriz Ramos',
          'email': 'ana.ramos@exemplo.com',
          'telefone': '45990000000',
          'cpf': '52998224725',
          'data_nascimento': '1996-07-14',
          'data_cadastro': '2025-03-12',
        }),
        200,
      ),
    ).buscarPerfil();

    expect(perfil.desde, '12/03/2025');
  });

  test('buscarPerfil sem data_cadastro deixa desde vazio', () async {
    final perfil = await repositorio(
      http.Response(
        jsonEncode({
          'nome': 'Ana Beatriz Ramos',
          'email': 'ana.ramos@exemplo.com',
          'telefone': '45990000000',
          'cpf': '52998224725',
          'data_nascimento': '1996-07-14',
          'data_cadastro': null,
        }),
        200,
      ),
    ).buscarPerfil();

    expect(perfil.desde, '');
  });

  test('buscarPerfil traz o endereço atual', () async {
    final perfil = await repositorio(
      http.Response(
        jsonEncode({
          'id_aluno': 7,
          'nome': 'Ana Beatriz Ramos',
          'email': 'ana.ramos@exemplo.com',
          'telefone': '45990000000',
          'status': true,
          'cpf': '52998224725',
          'data_nascimento': '1996-07-14',
          'restricao_medica': null,
          'observacao_saude': null,
          'endereco': {
            'rua': 'Rua XV de Novembro',
            'numero': '100',
            'bairro': 'Centro',
            'cidade': 'Curitiba',
            'uf': 'PR',
            'cep': '80000000',
            'pais': 'Brasil',
          },
        }),
        200,
      ),
    ).buscarPerfil();

    expect(perfil.endereco, {
      'rua': 'Rua XV de Novembro',
      'numero': '100',
      'bairro': 'Centro',
      'cidade': 'Curitiba',
      'uf': 'PR',
      'cep': '80000000',
      'pais': 'Brasil',
    });
  });

  test('buscarPerfil sem endereço deixa o endereço nulo', () async {
    final perfil = await repositorio(
      http.Response(
        jsonEncode({
          'nome': 'Ana Beatriz Ramos',
          'email': 'ana.ramos@exemplo.com',
          'telefone': '45990000000',
          'cpf': '52998224725',
          'data_nascimento': '1996-07-14',
          'endereco': null,
        }),
        200,
      ),
    ).buscarPerfil();

    expect(perfil.endereco, isNull);
  });

  test('atualizarPerfil envia só o telefone quando não há endereço', () async {
    http.Request? enviada;
    await repositorio(
      http.Response('{}', 200),
      (request) => enviada = request,
    ).atualizarPerfil(telefone: '45988887777');

    expect(enviada!.method, 'PATCH');
    expect(enviada!.url.path, '/aluno/7');
    expect(jsonDecode(enviada!.body), {'telefone': '45988887777'});
  });

  test('atualizarPerfil envia telefone e endereço', () async {
    http.Request? enviada;
    const endereco = {
      'rua': 'Rua XV de Novembro',
      'numero': '100',
      'bairro': 'Centro',
      'cidade': 'Curitiba',
      'uf': 'PR',
      'cep': '80000000',
    };
    await repositorio(
      http.Response('{}', 200),
      (request) => enviada = request,
    ).atualizarPerfil(telefone: '45988887777', endereco: endereco);

    expect(jsonDecode(enviada!.body), {
      'telefone': '45988887777',
      'endereco': endereco,
    });
  });

  test('atualizarPerfil com removerEndereco envia endereco null', () async {
    http.Request? enviada;
    await repositorio(
      http.Response('{}', 200),
      (request) => enviada = request,
    ).atualizarPerfil(telefone: '45988887777', removerEndereco: true);

    expect(jsonDecode(enviada!.body), {
      'telefone': '45988887777',
      'endereco': null,
    });
  });

  test('atualizarPerfil com endereco e removerEndereco envia so o objeto', () async {
    http.Request? enviada;
    const endereco = {'rua': 'Rua XV de Novembro', 'cep': '80000000'};
    await repositorio(
      http.Response('{}', 200),
      (request) => enviada = request,
    ).atualizarPerfil(
      telefone: '45988887777',
      endereco: endereco,
    );

    expect(jsonDecode(enviada!.body)['endereco'], endereco);
  });

  test('403 do backend sobe como ApiException com o código', () async {
    await expectLater(
      repositorio(
        http.Response(
          jsonEncode({'codigo': 'ACESSO_NEGADO', 'mensagem': 'x'}),
          403,
        ),
      ).atualizarPerfil(telefone: '45988887777'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 403)
            .having((e) => e.codigo, 'codigo', 'ACESSO_NEGADO'),
      ),
    );
  });

  test('buscarPerfil traz restrição e observação salvas', () async {
    final perfil = await repositorio(
      http.Response(
        jsonEncode({
          'nome': 'Ana Beatriz Ramos',
          'email': 'ana.ramos@exemplo.com',
          'telefone': '45990000000',
          'cpf': '52998224725',
          'data_nascimento': '1996-07-14',
          'restricao_medica': 'Lesão no joelho',
          'observacao_saude': 'Usa losartana',
        }),
        200,
      ),
    ).buscarPerfil();

    expect(perfil.restricaoMedica, 'Lesão no joelho');
    expect(perfil.observacoesSaude, 'Usa losartana');
  });

  test('atualizarSaude envia restrição e observação no PATCH do aluno', () async {
    http.Request? enviada;
    await repositorio(
      http.Response('{}', 200),
      (request) => enviada = request,
    ).atualizarSaude(restricaoMedica: 'Lesão no joelho', observacaoSaude: '');

    expect(enviada!.method, 'PATCH');
    expect(enviada!.url.path, '/aluno/7');
    expect(jsonDecode(enviada!.body), {
      'restricao_medica': 'Lesão no joelho',
      'observacao_saude': '',
    });
  });

  test('atualizarPerfil envia telefone, endereço e saúde no PATCH do aluno', () async {
    http.Request? enviada;
    const endereco = {
      'rua': 'Rua XV de Novembro',
      'numero': '100',
      'cep': '80000000',
    };
    await repositorio(
      http.Response('{}', 200),
      (request) => enviada = request,
    ).atualizarPerfil(
      telefone: '45988887777',
      endereco: endereco,
      restricaoMedica: 'Lesão no joelho',
      observacaoSaude: 'Usa losartana',
    );

    expect(enviada!.method, 'PATCH');
    expect(enviada!.url.path, '/aluno/7');
    expect(jsonDecode(enviada!.body), {
      'telefone': '45988887777',
      'endereco': endereco,
      'restricao_medica': 'Lesão no joelho',
      'observacao_saude': 'Usa losartana',
    });
  });

  test('atualizarPerfil com saúde vazia envia campos vazios', () async {
    http.Request? enviada;
    await repositorio(
      http.Response('{}', 200),
      (request) => enviada = request,
    ).atualizarPerfil(
      telefone: '45988887777',
      restricaoMedica: '',
      observacaoSaude: '',
    );

    expect(jsonDecode(enviada!.body), {
      'telefone': '45988887777',
      'restricao_medica': '',
      'observacao_saude': '',
    });
  });
}
