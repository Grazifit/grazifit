@Timeout(Duration(minutes: 2))
library;

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:grazifit_backend/database/database.dart';
import 'package:grazifit_backend/features/auth/auth_controller.dart';
import 'package:grazifit_backend/features/auth/auth_repository.dart';
import 'package:grazifit_backend/features/auth/auth_service.dart';
import 'package:grazifit_backend/features/auth/criptografia.dart';
import 'package:grazifit_backend/features/auth/token_service.dart';
import 'package:grazifit_backend/shared/middleware/error_handler.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import 'agendamento_banco_teste.dart' show cpfValido;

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

/// Senha de teste: o hash e o proprio texto com prefixo.
class _SenhaFalsa implements SenhaHasher {
  @override
  String gerarHash(String senha) => 'hash:$senha';

  @override
  bool verificar({required String senha, required String hashArmazenado}) =>
      hashArmazenado == gerarHash(senha);
}

const _senhaCorreta = 'hash:senha-correta';
const _anterior = '2000-01-01 00:00:00+00';

void main() {
  late GraziDatabase db;
  var bancoValidado = false;
  final tokens = TokenService(
    chaveBase64: base64Encode(List<int>.generate(32, (i) => i)),
  );
  final marca = DateTime.now().microsecondsSinceEpoch;
  String emailAluno(String rotulo) => '$rotulo.ultacesso.$marca@exemplo.test';

  AuthController novoController() => AuthController(
    AuthService(AuthRepository(db), _SenhaFalsa(), tokens),
  );

  /// Login pelo mesmo pipeline do servidor, com o errorHandler.
  Future<Response> login(String email, String senha) async {
    final handler = const Pipeline()
        .addMiddleware(errorHandler())
        .addHandler(novoController().router.call);
    return await handler(
      Request(
        'POST',
        Uri.parse('http://localhost/auth/login'),
        body: jsonEncode({'email': email, 'senha': senha}),
      ),
    );
  }

  /// Quantidade de sessoes gravadas para o aluno.
  Future<int> sessoesDo(int idAluno) async {
    final linha = await db
        .customSelect(
          r'SELECT count(*)::int AS total FROM sessao_auth '
          r"WHERE papel = 'aluno' AND id_usuario = $1",
          variables: [Variable.withInt(idAluno)],
        )
        .getSingle();
    return linha.read<int>('total');
  }

  /// Faz qualquer UPDATE de data_ultimo_acesso falhar para contas de teste.
  Future<void> ativarFalhaUltimoAcesso() async {
    await db.customStatement('''
      CREATE OR REPLACE FUNCTION falha_ultimo_acesso_teste()
      RETURNS trigger AS \$\$
      BEGIN
        IF NEW.email LIKE '%.ultacesso.%@exemplo.test' THEN
          RAISE EXCEPTION 'falha simulada na gravacao';
        END IF;
        RETURN NEW;
      END
      \$\$ LANGUAGE plpgsql
    ''');
    await db.customStatement(
      'DROP TRIGGER IF EXISTS falha_ultimo_acesso_teste ON aluno',
    );
    await db.customStatement(
      'CREATE TRIGGER falha_ultimo_acesso_teste '
      'BEFORE UPDATE OF data_ultimo_acesso ON aluno '
      'FOR EACH ROW EXECUTE FUNCTION falha_ultimo_acesso_teste()',
    );
  }

  Future<void> desativarFalhaUltimoAcesso() async {
    await db.customStatement(
      'DROP TRIGGER IF EXISTS falha_ultimo_acesso_teste ON aluno',
    );
    await db.customStatement(
      'DROP FUNCTION IF EXISTS falha_ultimo_acesso_teste()',
    );
  }

  Future<Map<String, dynamic>> corpoDe(Response resposta) async =>
      jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;

  /// Aluno com senha conhecida. Sem `ultimoAcesso`, a coluna fica nula.
  Future<int> inserirAluno(
    String email, {
    required bool status,
    String? ultimoAcesso,
  }) async {
    final cpf = cpfValido(
      300000000 + (DateTime.now().microsecondsSinceEpoch % 600000000),
    );
    final linha = await db
        .customSelect(
          r'''
          INSERT INTO aluno (cpf, senha_hash, nome, data_nascimento,
                             telefone, email, status)
          VALUES ($1, $2, 'Aluno Acesso', '1995-03-20', '11999990000', $3, $4)
          RETURNING id_aluno AS id
          ''',
          variables: [
            Variable.withString(cpf),
            Variable.withString(_senhaCorreta),
            Variable.withString(email),
            Variable.withBool(status),
          ],
        )
        .getSingle();
    final id = linha.read<int>('id');
    if (ultimoAcesso != null) {
      await db.customStatement(
        'UPDATE aluno SET data_ultimo_acesso = \$1::timestamptz '
        'WHERE id_aluno = \$2',
        [ultimoAcesso, id],
      );
    }
    return id;
  }

  /// Valor de `data_ultimo_acesso` como texto, ou nulo.
  Future<String?> ultimoAcesso(int idAluno) async {
    final linha = await db
        .customSelect(
          r'SELECT data_ultimo_acesso::text AS valor FROM aluno '
          r'WHERE id_aluno = $1',
          variables: [Variable.withInt(idAluno)],
        )
        .getSingle();
    return linha.read<String?>('valor');
  }

  Future<bool> posteriorA(int idAluno, String referencia) async {
    final linha = await db
        .customSelect(
          r'SELECT data_ultimo_acesso > $2::timestamptz AS depois '
          r'FROM aluno WHERE id_aluno = $1',
          variables: [
            Variable.withInt(idAluno),
            Variable.withString(referencia),
          ],
        )
        .getSingle();
    return linha.read<bool>('depois');
  }

  setUpAll(() async {
    db = _abrirBancoDeTeste();
    bancoValidado = true;
    try {
      await db.customSelect('SELECT 1').getSingle();
    } catch (e) {
      fail(
        'nao foi possivel conectar ao banco de teste.\n'
        'rode antes:  docker compose up -d\n'
        'e confira a TEST_DATABASE_URL no .env (a URL nao e impressa).\n'
        'tipo do erro: ${e.runtimeType}',
      );
    }
  });

  tearDownAll(() async {
    if (!bancoValidado) return;
    const filtro = "LIKE '%.ultacesso.%@exemplo.test'";
    await db.customStatement(
      "DELETE FROM sessao_auth WHERE papel = 'aluno' AND id_usuario IN "
      '(SELECT id_aluno FROM aluno WHERE email $filtro)',
    );
    await db.customStatement(
      "DELETE FROM sessao_auth WHERE papel = 'admin' AND id_usuario IN "
      '(SELECT id_admin FROM admin WHERE email $filtro)',
    );
    await desativarFalhaUltimoAcesso();
    await db.customStatement('DELETE FROM aluno WHERE email $filtro');
    await db.customStatement('DELETE FROM admin WHERE email $filtro');
    await db.close();
  });

  test('primeiro login grava a data e devolve primeiro_acesso verdadeiro', () async {
    final email = emailAluno('primeiro');
    final id = await inserirAluno(email, status: true);
    expect(await ultimoAcesso(id), isNull);

    final resposta = await login(email, 'senha-correta');

    expect(resposta.statusCode, 200);
    expect((await corpoDe(resposta))['primeiro_acesso'], isTrue);
    expect(await ultimoAcesso(id), isNotNull);
    expect(await sessoesDo(id), 1);
  });

  test('login seguinte: primeiro_acesso false e data atualizada', () async {
    final email = emailAluno('seguinte');
    final id = await inserirAluno(email, status: true, ultimoAcesso: _anterior);

    final resposta = await login(email, 'senha-correta');

    expect(resposta.statusCode, 200);
    expect((await corpoDe(resposta))['primeiro_acesso'], isFalse);
    expect(await posteriorA(id, _anterior), isTrue);
    expect(await sessoesDo(id), 1);
  });

  test('falha ao gravar o ultimo acesso nao deixa sessao criada', () async {
    final email = emailAluno('falhagravacao');
    final id = await inserirAluno(email, status: true, ultimoAcesso: _anterior);
    await ativarFalhaUltimoAcesso();
    try {
      final resposta = await login(email, 'senha-correta');

      expect(resposta.statusCode, 500);
      expect((await corpoDe(resposta))['codigo'], 'ERRO_INTERNO');
      expect(await sessoesDo(id), 0);
      expect(await posteriorA(id, _anterior), isFalse);
    } finally {
      await desativarFalhaUltimoAcesso();
    }
  });

  test('senha errada nao altera a data do ultimo acesso', () async {
    final email = emailAluno('senhaerrada');
    final id = await inserirAluno(email, status: true, ultimoAcesso: _anterior);
    final antes = await ultimoAcesso(id);

    final resposta = await login(email, 'senha-errada');

    expect(resposta.statusCode, 401);
    expect(await ultimoAcesso(id), antes);
  });

  test('senha errada em aluno nunca acessado segue nula', () async {
    final email = emailAluno('senhaerradanula');
    final id = await inserirAluno(email, status: true);

    final resposta = await login(email, 'senha-errada');

    expect(resposta.statusCode, 401);
    expect(await ultimoAcesso(id), isNull);
  });

  test('conta inativa com senha certa nao altera a data', () async {
    final email = emailAluno('inativo');
    final id = await inserirAluno(email, status: false, ultimoAcesso: _anterior);

    final resposta = await login(email, 'senha-correta');

    expect(resposta.statusCode, 401);
    expect(await posteriorA(id, _anterior), isFalse);
    expect(await ultimoAcesso(id), isNotNull);
  });

  test('admin: login sem primeiro_acesso verdadeiro', () async {
    final email = emailAluno('admin');
    await db.customStatement(
      'INSERT INTO admin (cpf, senha_hash, nome, telefone, email) '
      'VALUES (\$1, \$2, \'Admin Acesso\', \'11999990000\', \$3)',
      [cpfValido(100000000 + marca % 100000000), _senhaCorreta, email],
    );

    final resposta = await login(email, 'senha-correta');

    expect(resposta.statusCode, 200);
    expect((await corpoDe(resposta))['primeiro_acesso'], isFalse);
  });
}
