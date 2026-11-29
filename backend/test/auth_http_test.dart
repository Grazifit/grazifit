import 'dart:async';
import 'dart:convert';

import 'package:grazifit_backend/features/auth/auth_controller.dart';
import 'package:grazifit_backend/features/auth/auth_repository.dart';
import 'package:grazifit_backend/features/auth/auth_service.dart';
import 'package:grazifit_backend/features/auth/criptografia.dart';
import 'package:grazifit_backend/features/auth/protecao_login.dart';
import 'package:grazifit_backend/features/auth/token_service.dart';
import 'package:grazifit_backend/shared/autorizacao/identidade.dart';
import 'package:grazifit_backend/shared/middleware/identidade_middleware.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:test/test.dart';

class _Repo implements AuthRepository {
  bool ativa = true;
  final Map<String, TokenValidado> sessoes = {};

  @override
  Future<List<ContaAutenticacao>> buscarPorEmail(String email) async => [
    const ContaAutenticacao(
      identidade: Identidade(id: 1, papel: Papel.admin),
      nome: 'Admin',
      senhaHash: 'hash:correta',
      ativa: true,
    ),
  ];

  @override
  Future<bool> contaAtiva(Identidade identidade) async => ativa;

  /// Alunos cujo acesso o login registrou.
  final List<int> acessosAluno = [];

  @override
  Future<bool> registrarSessao(
    TokenEmitido token,
    Identidade identidade, {
    required String senhaHashEsperada,
  }) async {
    sessoes[token.jtiHash] = TokenValidado(
      identidade: identidade,
      jtiHash: token.jtiHash,
      expiraEm: token.expiraEm,
    );
    if (identidade.papel != Papel.aluno) return false;
    final primeiro = !acessosAluno.contains(identidade.id);
    acessosAluno.add(identidade.id);
    return primeiro;
  }

  @override
  Future<bool> sessaoAtiva(TokenValidado token) async {
    final salva = sessoes[token.jtiHash];
    return salva != null &&
        salva.identidade.id == token.identidade.id &&
        salva.identidade.papel == token.identidade.papel;
  }

  @override
  Future<bool> revogarSessao(TokenValidado token) async =>
      sessoes.remove(token.jtiHash) != null;

  @override
  Future<void> limparSessoesExpiradas() async {}
}

class _Hasher implements SenhaHasher {
  @override
  String gerarHash(String senha) => 'hash:$senha';

  @override
  bool verificar({required String senha, required String hashArmazenado}) =>
      hashArmazenado == gerarHash(senha);
}

class _RepoLenta extends _Repo {
  final liberacao = Completer<void>();

  @override
  Future<List<ContaAutenticacao>> buscarPorEmail(String email) async {
    await liberacao.future;
    return super.buscarPorEmail(email);
  }
}

void main() {
  final repo = _Repo();
  final tokens = TokenService(
    chaveBase64: base64Encode(List<int>.generate(32, (i) => i)),
  );
  final auth = AuthController(AuthService(repo, _Hasher(), tokens));
  final router = Router()
    ..mount('/', auth.router.call)
    ..get('/health', (Request _) => Response.ok('ok'))
    ..get('/protegida', (Request request) {
      final identidade = identidadeDaRequisicao(request)!;
      return Response.ok('${identidade.papel.name}:${identidade.id}');
    });
  final handler = const Pipeline()
      .addMiddleware(identidadeMiddleware(tokens, repo))
      .addHandler(router.call);

  test('healthcheck e publico e nao exige token', () async {
    final resposta = await handler(
      Request('GET', Uri.parse('http://localhost/health')),
    );

    expect(resposta.statusCode, 200);
    expect(await resposta.readAsString(), 'ok');
  });

  test('login emite token que identifica a chamada protegida', () async {
    final login = await handler(
      Request(
        'POST',
        Uri.parse('http://localhost/auth/login'),
        body: jsonEncode({'email': 'admin@exemplo.com', 'senha': 'correta'}),
      ),
    );
    expect(login.statusCode, 200);
    final json = jsonDecode(await login.readAsString()) as Map<String, dynamic>;
    expect(json['token_type'], 'Bearer');
    expect(json['expires_in'], 3600);
    expect((json['usuario'] as Map<String, dynamic>)['papel'], 'admin');

    final protegida = await handler(
      Request(
        'GET',
        Uri.parse('http://localhost/protegida'),
        headers: {'Authorization': 'Bearer ${json['access_token']}'},
      ),
    );
    expect(protegida.statusCode, 200);
    expect(await protegida.readAsString(), 'admin:1');

    repo.ativa = false;
    final desativada = await handler(
      Request(
        'GET',
        Uri.parse('http://localhost/protegida'),
        headers: {'Authorization': 'Bearer ${json['access_token']}'},
      ),
    );
    expect(desativada.statusCode, 401);
  });

  test('logout revoga a sessao atual e permite um novo login', () async {
    repo.ativa = true;

    Future<String> entrar() async {
      final resposta = await handler(
        Request(
          'POST',
          Uri.parse('http://localhost/auth/login'),
          body: jsonEncode({'email': 'admin@exemplo.com', 'senha': 'correta'}),
        ),
      );
      expect(resposta.statusCode, 200);
      final json =
          jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
      return json['access_token'] as String;
    }

    final tokenEncerrado = await entrar();
    final logout = await handler(
      Request(
        'POST',
        Uri.parse('http://localhost/auth/logout'),
        headers: {'Authorization': 'Bearer $tokenEncerrado'},
      ),
    );
    expect(logout.statusCode, 204);

    final reutilizacao = await handler(
      Request(
        'GET',
        Uri.parse('http://localhost/protegida'),
        headers: {'Authorization': 'Bearer $tokenEncerrado'},
      ),
    );
    expect(reutilizacao.statusCode, 401);

    final novoToken = await entrar();
    expect(novoToken, isNot(tokenEncerrado));
    final novaSessao = await handler(
      Request(
        'GET',
        Uri.parse('http://localhost/protegida'),
        headers: {'Authorization': 'Bearer $novoToken'},
      ),
    );
    expect(novaSessao.statusCode, 200);
  });

  test('login errado e rota sem token retornam envelope', () async {
    repo.ativa = true;
    final login = await handler(
      Request(
        'POST',
        Uri.parse('http://localhost/auth/login'),
        body: jsonEncode({'email': 'admin@exemplo.com', 'senha': 'errada'}),
      ),
    );
    expect(login.statusCode, 401);
    final erroLogin =
        jsonDecode(await login.readAsString()) as Map<String, dynamic>;
    expect(erroLogin['codigo'], 'CREDENCIAIS_INVALIDAS');

    final protegida = await handler(
      Request('GET', Uri.parse('http://localhost/protegida')),
    );
    expect(protegida.statusCode, 401);
    final erroToken =
        jsonDecode(await protegida.readAsString()) as Map<String, dynamic>;
    expect(erroToken['codigo'], 'TOKEN_INVALIDO');
  });

  test('e-mail fora do formato no login -> 400 EMAIL_INVALIDO', () async {
    final login = await handler(
      Request(
        'POST',
        Uri.parse('http://localhost/auth/login'),
        body: jsonEncode({'email': '..@a.com', 'senha': 'correta'}),
      ),
    );
    expect(login.statusCode, 400);
    final json = jsonDecode(await login.readAsString()) as Map<String, dynamic>;
    expect(json['codigo'], 'EMAIL_INVALIDO');
  });

  test(
    'login retorna 429 e Retry-After sem confiar em X-Forwarded-For',
    () async {
      final protecao = ProtecaoLogin(
        maxTentativasIp: 2,
        maxTentativasConta: 20,
        inicioBackoff: 20,
      );
      final controller = AuthController(
        AuthService(_Repo(), _Hasher(), tokens),
        protecao: protecao,
      );
      final protegido = controller.router.call;

      Future<Response> tentar(String ipFalso) => protegido(
        Request(
          'POST',
          Uri.parse('http://localhost/auth/login'),
          headers: {'X-Forwarded-For': ipFalso},
          body: jsonEncode({'email': 'admin@exemplo.com', 'senha': 'errada'}),
        ),
      );

      expect((await tentar('192.0.2.1')).statusCode, 401);
      expect((await tentar('192.0.2.2')).statusCode, 401);
      final limitada = await tentar('192.0.2.3');
      expect(limitada.statusCode, 429);
      expect(limitada.headers['retry-after'], '900');
      final erro =
          jsonDecode(await limitada.readAsString()) as Map<String, dynamic>;
      expect(erro['codigo'], 'MUITAS_TENTATIVAS');
    },
  );

  test('saturacao global rejeita sem iniciar segunda verificacao', () async {
    final repoLenta = _RepoLenta();
    final controller = AuthController(
      AuthService(repoLenta, _Hasher(), tokens),
      protecao: ProtecaoLogin(maxArgon2EmAndamento: 1),
    );
    Future<Response> tentar() => controller.router.call(
      Request(
        'POST',
        Uri.parse('http://localhost/auth/login'),
        body: jsonEncode({'email': 'admin@exemplo.com', 'senha': 'correta'}),
      ),
    );

    final primeira = tentar();
    final segunda = await tentar();
    expect(segunda.statusCode, 429);
    expect(segunda.headers['retry-after'], '1');
    repoLenta.liberacao.complete();
    expect((await primeira).statusCode, 200);
  });

  test('bloqueio permanente nao anuncia Retry-After', () async {
    final controller = AuthController(
      AuthService(_Repo(), _Hasher(), tokens),
      protecao: ProtecaoLogin(maxTentativasIp: 1, maxInfracoesIp: 1),
    );
    Future<Response> tentar() => controller.router.call(
      Request(
        'POST',
        Uri.parse('http://localhost/auth/login'),
        body: jsonEncode({'email': 'admin@exemplo.com', 'senha': 'errada'}),
      ),
    );

    expect((await tentar()).statusCode, 401);
    final bloqueada = await tentar();
    expect(bloqueada.statusCode, 429);
    expect(bloqueada.headers.containsKey('retry-after'), isFalse);
    expect((await tentar()).statusCode, 429);
  });
}
