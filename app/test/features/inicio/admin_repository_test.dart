import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/features/inicio/data/admin_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('buscarUsuarios guarda o id_aluno e a situacao de cada aluno', () async {
    http.Request? enviada;
    final repositorio = AdminRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async {
          enviada = request;
          return http.Response(
            jsonEncode({
              'itens': [
                {
                  'id_aluno': 7,
                  'nome': 'Ana Souza',
                  'email': 'ana@exemplo.com',
                  'telefone': '45999990000',
                  'status': true,
                },
                {
                  'id_aluno': 9,
                  'nome': 'Bruno Lima',
                  'email': 'bruno@exemplo.com',
                  'telefone': '45988880000',
                  'status': false,
                },
              ],
            }),
            200,
          );
        }),
      ),
    );

    final dados = await repositorio.buscarUsuarios();

    expect(enviada!.url.path, '/aluno');
    expect(dados.alunos.map((a) => a.id), [7, 9]);
    expect(dados.alunos.map((a) => a.ativo), [true, false]);
    expect(dados.alunos.map((a) => a.status), ['Ativo', 'Inativo']);
  });
  test('buscarUsuarios pede limit 10 e offset da página, sem status', () async {
    final consultas = <Map<String, String>>[];
    final repositorio = AdminRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async {
          consultas.add(request.url.queryParameters);
          return http.Response(jsonEncode({'itens': [], 'total': 25}), 200);
        }),
      ),
    );

    await repositorio.buscarUsuarios();
    await repositorio.buscarUsuarios(pagina: 3);

    expect(consultas[0], {'limit': '10', 'offset': '0'});
    expect(consultas[1], {'limit': '10', 'offset': '20'});
  });

  test('buscarUsuarios envia status conforme o filtro (CA-22)', () async {
    final consultas = <Map<String, String>>[];
    final repositorio = AdminRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async {
          consultas.add(request.url.queryParameters);
          return http.Response(jsonEncode({'itens': [], 'total': 0}), 200);
        }),
      ),
    );

    await repositorio.buscarUsuarios(ativo: true);
    await repositorio.buscarUsuarios(pagina: 2, ativo: false);

    expect(consultas[0], {'limit': '10', 'offset': '0', 'status': 'ativo'});
    expect(consultas[1], {'limit': '10', 'offset': '10', 'status': 'inativo'});
  });

  test('buscarUsuarios lê o total da resposta', () async {
    final repositorio = AdminRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'itens': [
                {'id_aluno': 1, 'nome': 'Ana', 'status': true},
              ],
              'total': 23,
            }),
            200,
          );
        }),
      ),
    );

    final dados = await repositorio.buscarUsuarios();

    expect(dados.alunos, hasLength(1));
    expect(dados.totalAlunos, 23);
  });

  test('sem total na resposta, o total vale o tamanho da lista', () async {
    final repositorio = AdminRepositoryHttp(
      ApiClient(
        baseUrl: 'http://api.teste',
        client: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'itens': [
                {'id_aluno': 1, 'nome': 'Ana', 'status': true},
                {'id_aluno': 2, 'nome': 'Bia', 'status': true},
              ],
            }),
            200,
          );
        }),
      ),
    );

    final dados = await repositorio.buscarUsuarios();

    expect(dados.totalAlunos, 2);
  });
}
