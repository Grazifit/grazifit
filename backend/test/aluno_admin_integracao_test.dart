@Timeout(Duration(minutes: 3))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show Variable;
import 'package:grazifit_backend/database/database.dart';
import 'package:grazifit_backend/features/auth/auth_controller.dart';
import 'package:grazifit_backend/features/auth/auth_repository.dart';
import 'package:grazifit_backend/features/auth/auth_service.dart';
import 'package:grazifit_backend/features/auth/criptografia.dart';
import 'package:grazifit_backend/features/auth/token_service.dart';
import 'package:grazifit_backend/features/pessoas/aluno/aluno_controller.dart';
import 'package:grazifit_backend/features/pessoas/aluno/aluno_repository.dart';
import 'package:grazifit_backend/features/pessoas/aluno/aluno_service.dart';
import 'package:grazifit_backend/shared/middleware/error_handler.dart';
import 'package:grazifit_backend/shared/middleware/identidade_middleware.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:test/test.dart';

/// Variavel do `.env` com a URL do banco de teste. Nunca a DATABASE_URL.
const _variavelBancoDeTeste = 'TEST_DATABASE_URL';

/// Abre o banco de teste. Aborta antes de qualquer escrita se o nome do
/// banco nao terminar em `_test`. Nenhuma mensagem traz a URL.
GraziDatabase _abrirBancoDeTeste() {
  final url = Platform.environment[_variavelBancoDeTeste];
  if (url == null || url.isEmpty) {
    throw StateError(
      'TEST_DATABASE_URL nao esta definida no ambiente deste processo.',
    );
  }

  final banco = traduzirDatabaseUrl(url).endpoint.database;
  if (!banco.endsWith('_test')) {
    throw StateError(
      'TEST_DATABASE_URL nao aponta para banco de teste: o nome deve '
      'terminar em _test. Nenhuma escrita foi feita.',
    );
  }

  return GraziDatabase.fromUrl(url);
}

final _aleatorio = Random();

/// CPF valido pelo digito verificador, gerado ao acaso.
String _cpfAleatorio() {
  final base = List<int>.generate(9, (_) => _aleatorio.nextInt(10));
  if (base.toSet().length == 1) base[0] = (base[0] + 1) % 10;
  int digito(List<int> numeros) {
    var soma = 0;
    for (var i = 0; i < numeros.length; i++) {
      soma += numeros[i] * (numeros.length + 1 - i);
    }
    final resto = soma % 11;
    return resto < 2 ? 0 : 11 - resto;
  }

  final d1 = digito(base);
  final d2 = digito([...base, d1]);
  return [...base, d1, d2].join();
}

const _senhaAntiga = 'Antiga123#';
const _senhaNova = 'Nova1234#';
const _senhaAdmin = 'Admin123#';

void main() {
  late GraziDatabase db;
  late Handler handler;
  late SenhaHasher hasher;
  var bancoValidado = false;

  final marca = DateTime.now().microsecondsSinceEpoch;
  final emailAdmin = 'admin.gerencia.$marca@exemplo.test';
  final ruaMarca = 'Rua Gerencia $marca';
  var contador = 0;

  /// Saida de `print` capturada nas requisicoes, para conferir o log.
  final log = <String>[];

  Future<Response> chamar(
    String metodo,
    String caminho, {
    String? token,
    Object? corpo,
  }) {
    return runZoned(
      () async => handler(
        Request(
          metodo,
          Uri.parse('http://localhost$caminho'),
          body: corpo == null ? null : jsonEncode(corpo),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': ?(token == null ? null : 'Bearer $token'),
          },
        ),
      ),
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, linha) => log.add(linha),
      ),
    );
  }

  Future<Map<String, dynamic>> corpoDe(Response resposta) async =>
      jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;

  Future<String> entrar(String email, String senha) async {
    final resposta = await chamar(
      'POST',
      '/auth/login',
      corpo: {'email': email, 'senha': senha},
    );
    expect(resposta.statusCode, 200, reason: 'login de $email');
    return (await corpoDe(resposta))['access_token'] as String;
  }

  Future<int> statusLogin(String email, String senha) async => (await chamar(
    'POST',
    '/auth/login',
    corpo: {'email': email, 'senha': senha},
  )).statusCode;

  late String tokenAdmin;

  /// Cria um aluno pela rota do admin e devolve id e e-mail.
  Future<({int id, String email})> novoAluno({bool comEndereco = false}) async {
    contador++;
    final email = 'aluno.gerencia.$marca.$contador@exemplo.test';
    final resposta = await chamar(
      'POST',
      '/aluno',
      token: tokenAdmin,
      corpo: {
        'cpf': _cpfAleatorio(),
        'senha': _senhaAntiga,
        'nome': 'Aluno Gerencia',
        'telefone': '11900000000',
        'email': email,
        'data_nascimento': '1995-03-20',
        if (comEndereco)
          'endereco': {
            'rua': '$ruaMarca $contador',
            'numero': '10',
            'bairro': 'Centro',
            'cidade': 'Cascavel',
            'uf': 'PR',
            'cep': '85800000',
          },
      },
    );
    expect(resposta.statusCode, 201);
    final id = (await corpoDe(resposta))['id_aluno'] as int;
    return (id: id, email: email);
  }

  Future<int> contar(String sql, List<Object> valores) async {
    final linha = await db
        .customSelect(
          sql,
          variables: [
            for (final v in valores)
              v is int ? Variable.withInt(v) : Variable.withString('$v'),
          ],
        )
        .getSingle();
    return linha.read<int>('total');
  }

  setUpAll(() async {
    db = _abrirBancoDeTeste();
    bancoValidado = true;

    hasher = SenhaHasher(
      pepperBase64: base64Encode(
        List<int>.generate(32, (_) => _aleatorio.nextInt(256)),
      ),
    );
    final tokens = TokenService(
      chaveBase64: base64Encode(
        List<int>.generate(32, (_) => _aleatorio.nextInt(256)),
      ),
    );
    final authRepository = AuthRepository(db);
    final router = Router()
      ..mount(
        '/',
        AuthController(
          AuthService(authRepository, hasher, tokens),
        ).router.call,
      )
      ..mount(
        '/',
        AlunoController(
          AlunoService(AlunoRepository(db), hash: hasher.gerarHash),
        ).router.call,
      );
    handler = const Pipeline()
        .addMiddleware(errorHandler())
        .addMiddleware(identidadeMiddleware(tokens, authRepository))
        .addHandler(router.call);

    await db.customStatement(
      'INSERT INTO admin (cpf, senha_hash, nome, telefone, email) '
      "VALUES (\$1, \$2, 'Admin Gerencia', '11900000000', \$3)",
      [_cpfAleatorio(), hasher.gerarHash(_senhaAdmin), emailAdmin],
    );
    tokenAdmin = await entrar(emailAdmin, _senhaAdmin);
  });

  tearDownAll(() async {
    if (!bancoValidado) return;
    final padraoAluno = 'aluno.gerencia.$marca.%@exemplo.test';
    await db.customStatement(
      "DELETE FROM sessao_auth WHERE papel = 'aluno' AND id_usuario IN "
      '(SELECT id_aluno FROM aluno WHERE email LIKE \$1)',
      [padraoAluno],
    );
    await db.customStatement(
      "DELETE FROM sessao_auth WHERE papel = 'admin' AND id_usuario IN "
      '(SELECT id_admin FROM admin WHERE email = \$1)',
      [emailAdmin],
    );
    await db.customStatement(
      'DELETE FROM avaliacao WHERE id_aluno IN '
      '(SELECT id_aluno FROM aluno WHERE email LIKE \$1)',
      [padraoAluno],
    );
    await db.customStatement('DELETE FROM aluno WHERE email LIKE \$1', [
      padraoAluno,
    ]);
    await db.customStatement('DELETE FROM endereco WHERE rua LIKE \$1', [
      '$ruaMarca%',
    ]);
    await db.customStatement('DELETE FROM admin WHERE email = \$1', [
      emailAdmin,
    ]);
    await db.close();
  });

  group('redefinicao de senha pelo admin', () {
    test('nova senha entra, antiga nao, e o token antigo vira 401', () async {
      final aluno = await novoAluno();
      final tokenAntigo = await entrar(aluno.email, _senhaAntiga);
      expect(
        (await chamar('GET', '/aluno/${aluno.id}', token: tokenAntigo))
            .statusCode,
        200,
      );

      log.clear();
      final redefinicao = await chamar(
        'PATCH',
        '/aluno/${aluno.id}/senha',
        token: tokenAdmin,
        corpo: {'senha': _senhaNova},
      );
      expect(redefinicao.statusCode, 204);
      expect(await redefinicao.readAsString(), isEmpty);

      final reuso = await chamar(
        'GET',
        '/aluno/${aluno.id}',
        token: tokenAntigo,
      );
      expect(reuso.statusCode, 401);
      expect((await corpoDe(reuso))['codigo'], 'TOKEN_INVALIDO');

      expect(await statusLogin(aluno.email, _senhaAntiga), 401);
      final tokenNovo = await entrar(aluno.email, _senhaNova);
      expect(
        (await chamar('GET', '/aluno/${aluno.id}', token: tokenNovo))
            .statusCode,
        200,
      );

      final hash = await db
          .customSelect(
            'SELECT senha_hash FROM aluno WHERE id_aluno = \$1',
            variables: [Variable.withInt(aluno.id)],
          )
          .getSingle();
      final gravado = hash.read<String>('senha_hash');
      expect(gravado, startsWith(r'$argon2id$'));
      expect(gravado, isNot(contains(_senhaNova)));
      expect(log.join('\n'), isNot(contains(_senhaNova)), reason: 'log');
    });

    test('aluno nao redefine a propria senha: 403 e nada muda', () async {
      final aluno = await novoAluno();
      final token = await entrar(aluno.email, _senhaAntiga);

      final resposta = await chamar(
        'PATCH',
        '/aluno/${aluno.id}/senha',
        token: token,
        corpo: {'senha': _senhaNova},
      );

      expect(resposta.statusCode, 403);
      expect((await corpoDe(resposta))['codigo'], 'ACESSO_NEGADO');
      expect(await statusLogin(aluno.email, _senhaAntiga), 200);
    });

    test('senha fora de 8 a 12 -> 400 CAMPO_INVALIDO senha', () async {
      final aluno = await novoAluno();

      for (final senha in const ['Curta1#', 'Muitolonga12#']) {
        final resposta = await chamar(
          'PATCH',
          '/aluno/${aluno.id}/senha',
          token: tokenAdmin,
          corpo: {'senha': senha},
        );
        expect(resposta.statusCode, 400);
        final corpo = await corpoDe(resposta);
        expect(corpo['codigo'], 'CAMPO_INVALIDO');
        expect(corpo['campo'], 'senha');
      }
      expect(await statusLogin(aluno.email, _senhaAntiga), 200);
    });
  });

  group('edicao do cadastro pelo admin', () {
    test('grava CPF, nascimento e endereco e o GET do admin devolve', () async {
      final aluno = await novoAluno();
      final cpfNovo = _cpfAleatorio();
      final rua = '$ruaMarca editado';

      final edicao = await chamar(
        'PATCH',
        '/aluno/${aluno.id}',
        token: tokenAdmin,
        corpo: {
          'cpf': cpfNovo,
          'data_nascimento': '1988-07-09',
          'telefone': '11911112222',
          'endereco': {
            'rua': rua,
            'numero': '20',
            'bairro': 'Centro',
            'cidade': 'Cascavel',
            'uf': 'PR',
            'cep': '85800000',
          },
        },
      );
      expect(edicao.statusCode, 200);

      final lido = await corpoDe(
        await chamar('GET', '/aluno/${aluno.id}', token: tokenAdmin),
      );
      expect(lido['cpf'], cpfNovo);
      expect(lido['data_nascimento'], '1988-07-09');
      expect(lido['telefone'], '11911112222');
      expect((lido['endereco'] as Map<String, dynamic>)['rua'], rua);
      expect(lido.containsKey('restricao_medica'), isFalse);
      expect(lido.containsKey('observacao_saude'), isFalse);
      expect(lido.containsKey('senha_hash'), isFalse);
    });

    test('CPF e e-mail de outro aluno -> 409; regras -> 400', () async {
      final aluno = await novoAluno();
      final outro = await novoAluno();
      final cpfOutro = (await corpoDe(
        await chamar('GET', '/aluno/${outro.id}', token: tokenAdmin),
      ))['cpf'];

      final casos = <(Map<String, Object>, int, String, String)>[
        ({'cpf': cpfOutro as String}, 409, 'CPF_EM_USO', 'cpf'),
        ({'email': outro.email}, 409, 'EMAIL_EM_USO', 'email'),
        ({'cpf': '11111111111'}, 400, 'CPF_INVALIDO', 'cpf'),
        (
          {'data_nascimento': '2999-01-01'},
          400,
          'DATA_NASCIMENTO_INVALIDA',
          'data_nascimento',
        ),
      ];
      for (final (corpo, status, codigo, campo) in casos) {
        final resposta = await chamar(
          'PATCH',
          '/aluno/${aluno.id}',
          token: tokenAdmin,
          corpo: corpo,
        );
        expect(resposta.statusCode, status, reason: codigo);
        final erro = await corpoDe(resposta);
        expect(erro['codigo'], codigo);
        expect(erro['campo'], campo);
      }
    });

    test('admin com saude -> 403 e nada gravado', () async {
      final aluno = await novoAluno();
      final antes = await corpoDe(
        await chamar('GET', '/aluno/${aluno.id}', token: tokenAdmin),
      );

      final resposta = await chamar(
        'PATCH',
        '/aluno/${aluno.id}',
        token: tokenAdmin,
        corpo: {'cpf': _cpfAleatorio(), 'restricao_medica': 'Asma'},
      );

      expect(resposta.statusCode, 403);
      final depois = await corpoDe(
        await chamar('GET', '/aluno/${aluno.id}', token: tokenAdmin),
      );
      expect(depois['cpf'], antes['cpf']);
    });

    test('proprio aluno com CPF ou nascimento -> 403', () async {
      final aluno = await novoAluno();
      final token = await entrar(aluno.email, _senhaAntiga);

      for (final corpo in [
        {'cpf': _cpfAleatorio()},
        {'data_nascimento': '1990-01-01'},
      ]) {
        final resposta = await chamar(
          'PATCH',
          '/aluno/${aluno.id}',
          token: token,
          corpo: corpo,
        );
        expect(resposta.statusCode, 403);
      }
    });
  });

  group('exclusao pelo admin', () {
    test('sem historico: aluno e endereco saem', () async {
      final aluno = await novoAluno(comEndereco: true);
      final rua = '$ruaMarca $contador';

      final resposta = await chamar(
        'DELETE',
        '/aluno/${aluno.id}',
        token: tokenAdmin,
      );

      expect(resposta.statusCode, 204);
      expect(
        await contar(
          'SELECT count(*)::int AS total FROM aluno WHERE id_aluno = \$1',
          [aluno.id],
        ),
        0,
      );
      expect(
        await contar(
          'SELECT count(*)::int AS total FROM endereco WHERE rua = \$1',
          [rua],
        ),
        0,
      );
    });

    test('com historico: 409 REGISTRO_EM_USO e nada apagado', () async {
      final aluno = await novoAluno(comEndereco: true);
      final rua = '$ruaMarca $contador';
      await db.customStatement(
        'INSERT INTO avaliacao (id_aluno, peso, altura) VALUES (\$1, 70, 1.75)',
        [aluno.id],
      );

      final resposta = await chamar(
        'DELETE',
        '/aluno/${aluno.id}',
        token: tokenAdmin,
      );

      expect(resposta.statusCode, 409);
      expect((await corpoDe(resposta))['codigo'], 'REGISTRO_EM_USO');
      expect(
        await contar(
          'SELECT count(*)::int AS total FROM aluno WHERE id_aluno = \$1',
          [aluno.id],
        ),
        1,
      );
      expect(
        await contar(
          'SELECT count(*)::int AS total FROM endereco WHERE rua = \$1',
          [rua],
        ),
        1,
      );
    });
  });
}
