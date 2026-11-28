import 'dart:convert';

import 'package:grazifit_backend/database/database.dart';
import 'package:grazifit_backend/features/pessoas/professor/professor_controller.dart';
import 'package:grazifit_backend/features/pessoas/professor/professor_service.dart';
import 'package:grazifit_backend/shared/erros/professor_exception.dart';
import 'package:grazifit_backend/shared/autorizacao/identidade.dart';
import 'package:grazifit_backend/shared/middleware/error_handler.dart';
import 'package:grazifit_backend/shared/middleware/identidade_middleware.dart';
import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

class _ServicoFalso implements ProfessorService {
  ProfessorData? registro;
  Object? erro;
  int chamadas = 0;
  EnderecoDto? enderecoRecebido;
  EnderecoDto? enderecoAtualizacao;

  Future<T> _responder<T>(T Function() acao) async {
    chamadas++;
    if (erro case final falha?) throw falha;
    return acao();
  }

  @override
  Future<ProfessorData> criar({
    required Identidade identidade,
    required String cpf,
    required String senha,
    required String nome,
    required String telefone,
    required String email,
    EnderecoDto? endereco,
  }) => _responder(() {
    enderecoRecebido = endereco;
    return registro = ProfessorData(
      idProfessor: 1,
      idAdminCriador: identidade.id,
      cpf: cpf,
      senhaHash: 'hash-nao-publico',
      nome: nome,
      telefone: telefone,
      email: email,
      status: true,
    );
  });

  @override
  Future<ProfessorData> buscarPorId(Identidade identidade, int idProfessor) =>
      _responder(() {
        if (registro?.idProfessor != idProfessor) {
          throw const ProfessorNotFoundException();
        }
        return registro!;
      });

  @override
  Future<ProfessorData> atualizar({
    required Identidade identidade,
    required int idProfessor,
    String? nome,
    String? email,
    String? telefone,
    String? senha,
    bool? status,
    EnderecoDto? endereco,
  }) => _responder(() {
    enderecoAtualizacao = endereco;
    final anterior = registro;
    if (anterior == null || anterior.idProfessor != idProfessor) {
      throw const ProfessorNotFoundException();
    }
    return registro = ProfessorData(
      idProfessor: anterior.idProfessor,
      cpf: anterior.cpf,
      senhaHash: senha == null ? anterior.senhaHash : 'hash-alterado',
      nome: nome ?? anterior.nome,
      telefone: telefone ?? anterior.telefone,
      email: email ?? anterior.email,
      status: status ?? anterior.status,
    );
  });

  @override
  Future<void> deletar(Identidade identidade, int idProfessor) =>
      _responder(() {
        if (registro?.idProfessor != idProfessor) {
          throw const ProfessorNotFoundException();
        }
        registro = null;
      });
}

/// Roteia pelo errorHandler, como no servidor: exceções de endereço viram 400.
Future<Response> Function(Request) _comErrorHandler(Handler roteador) {
  final handler = const Pipeline()
      .addMiddleware(errorHandler())
      .addHandler(roteador);
  return (request) async => handler(request);
}

Future<Response> _requisitar(
  ProfessorController controller,
  String metodo,
  String caminho, {
  Object? corpo,
  Identidade? identidade = const Identidade(id: 7, papel: Papel.admin),
}) => _comErrorHandler(controller.router.call)(
  Request(
    metodo,
    Uri.parse('http://localhost$caminho'),
    body: corpo == null ? null : jsonEncode(corpo),
    headers: {'Content-Type': 'application/json'},
    context: {chaveIdentidadeContexto: ?identidade},
  ),
);

void main() {
  late _ServicoFalso service;
  late ProfessorController controller;

  setUp(() {
    service = _ServicoFalso();
    controller = ProfessorController(service);
  });

  test('CRUD HTTP retorna 201, 200, 200 e 204 sem expor senha', () async {
    final criacao = await _requisitar(
      controller,
      'POST',
      '/professor',
      corpo: {
        'cpf': '52998224725',
        'senha': 'Senha#123',
        'nome': 'Professor Teste',
        'telefone': '11999998888',
        'email': 'professor@exemplo.com',
      },
    );
    expect(criacao.statusCode, 201);
    final criado =
        jsonDecode(await criacao.readAsString()) as Map<String, dynamic>;
    expect(criado['id_professor'], 1);
    expect(criado, isNot(contains('senha')));
    expect(criado, isNot(contains('senha_hash')));

    final busca = await _requisitar(controller, 'GET', '/professor/1');
    expect(busca.statusCode, 200);

    final atualizacao = await _requisitar(
      controller,
      'PATCH',
      '/professor/1',
      corpo: {'nome': 'Nome Atualizado', 'status': false},
    );
    expect(atualizacao.statusCode, 200);
    final atualizado =
        jsonDecode(await atualizacao.readAsString()) as Map<String, dynamic>;
    expect(atualizado['nome'], 'Nome Atualizado');
    expect(atualizado['status'], isFalse);

    final exclusao = await _requisitar(controller, 'DELETE', '/professor/1');
    expect(exclusao.statusCode, 204);
  });

  group('regra de senha do professor', () {
    const recusadas = {
      'sem letra maiuscula': 'senhaboa1#',
      'sem caractere especial': 'Senhaboa12',
      'sete caracteres': 'Senha#1',
      'treze caracteres': 'Senhaboa123#x',
    };

    Map<String, Object> corpoCriacao(String senha) => {
      'cpf': '52998224725',
      'senha': senha,
      'nome': 'Professor Teste',
      'telefone': '11999998888',
      'email': 'professor@exemplo.com',
    };

    for (final caso in recusadas.entries) {
      test('POST recusa senha ${caso.key} antes do service', () async {
        final resposta = await _requisitar(
          controller,
          'POST',
          '/professor',
          corpo: corpoCriacao(caso.value),
        );

        expect(resposta.statusCode, 400);
        expect(service.registro, isNull);
      });

      test('PATCH recusa senha ${caso.key} sem trocar o hash', () async {
        await _requisitar(
          controller,
          'POST',
          '/professor',
          corpo: corpoCriacao('Senha#123'),
        );
        final hashAnterior = service.registro!.senhaHash;

        final resposta = await _requisitar(
          controller,
          'PATCH',
          '/professor/1',
          corpo: {'senha': caso.value},
        );

        expect(resposta.statusCode, 400);
        expect(service.registro!.senhaHash, hashAnterior);
      });
    }

    test('POST e PATCH aceitam senha valida', () async {
      final criacao = await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCriacao('Senhaboa1#'),
      );
      expect(criacao.statusCode, 201);

      final atualizacao = await _requisitar(
        controller,
        'PATCH',
        '/professor/1',
        corpo: {'senha': 'Nova#senha12'},
      );
      expect(atualizacao.statusCode, 200);
      expect(service.registro!.senhaHash, 'hash-alterado');
    });
  });

  test('valida forma do POST, PATCH e id antes de chamar o service', () async {
    expect(
      (await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: {},
      )).statusCode,
      400,
    );
    expect(
      (await _requisitar(
        controller,
        'PATCH',
        '/professor/1',
        corpo: {'status': 'sim'},
      )).statusCode,
      400,
    );
    expect(
      (await _requisitar(controller, 'GET', '/professor/abc')).statusCode,
      400,
    );
  });

  test('traduz excecoes de dominio para 400, 409 e 404', () async {
    service.erro = const ProfessorValidationException(
      CodigoErro.cpfInvalido,
      campo: 'cpf',
    );
    final invalido = await _requisitar(
      controller,
      'POST',
      '/professor',
      corpo: {
        'cpf': '123',
        'senha': 'Senha#123',
        'nome': 'Professor',
        'telefone': '11999998888',
        'email': 'professor@exemplo.com',
      },
    );
    expect(invalido.statusCode, 400);

    service.erro = const ProfessorConflictException(
      CodigoErro.emailEmUso,
      campo: 'email',
    );
    expect(
      (await _requisitar(controller, 'GET', '/professor/1')).statusCode,
      409,
    );

    service.erro = const ProfessorNotFoundException();
    final ausente = await _requisitar(controller, 'DELETE', '/professor/1');
    expect(ausente.statusCode, 404);
    final json =
        jsonDecode(await ausente.readAsString()) as Map<String, dynamic>;
    expect(json['codigo'], 'PROFESSOR_NAO_ENCONTRADO');
  });

  test('rejeita requisicao sem identidade', () async {
    final resposta = await _requisitar(
      controller,
      'GET',
      '/professor/1',
      identidade: null,
    );
    expect(resposta.statusCode, 401);
  });
  group('papel checado antes do corpo', () {
    const aluno = Identidade(id: 3, papel: Papel.aluno);

    test('POST de aluno com corpo invalido -> 403 ACESSO_NEGADO', () async {
      final resposta = await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: {},
        identidade: aluno,
      );

      expect(resposta.statusCode, 403);
      final json =
          jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
      expect(json['codigo'], 'ACESSO_NEGADO');
      expect(service.registro, isNull);
    });

    test('PATCH de aluno com corpo invalido -> 403 ACESSO_NEGADO', () async {
      final resposta = await _requisitar(
        controller,
        'PATCH',
        '/professor/1',
        corpo: {'status': 'sim'},
        identidade: aluno,
      );

      expect(resposta.statusCode, 403);
      final json =
          jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
      expect(json['codigo'], 'ACESSO_NEGADO');
    });

    test('admin com corpo invalido segue 400', () async {
      final resposta = await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: {},
      );

      expect(resposta.statusCode, 400);
    });
  });

  group('telefone do professor com 10 a 11 digitos', () {
    Map<String, Object?> corpoCom(String telefone) => {
      'cpf': '52998224725',
      'senha': 'Senha#123',
      'nome': 'Professor Teste',
      'telefone': telefone,
      'email': 'professor@exemplo.com',
    };

    for (final telefone in const ['abc', '119999988', '119999988887']) {
      test('POST recusa "$telefone" sem chegar ao service', () async {
        final resposta = await _requisitar(
          controller,
          'POST',
          '/professor',
          corpo: corpoCom(telefone),
        );

        expect(resposta.statusCode, 400);
        expect(service.registro, isNull);
      });

      test('PATCH recusa "$telefone"', () async {
        final resposta = await _requisitar(
          controller,
          'PATCH',
          '/professor/1',
          corpo: {'telefone': telefone},
        );

        expect(resposta.statusCode, 400);
      });
    }

    test('POST aceita "(11) 99999-8888"', () async {
      final resposta = await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCom('(11) 99999-8888'),
      );

      expect(resposta.statusCode, 201);
    });
  });

  group('endereco do professor', () {
    Map<String, Object?> enderecoValido() => {
      'rua': 'Rua das Flores',
      'numero': '120',
      'complemento': 'Apto 3',
      'bairro': 'Centro',
      'cidade': 'Cascavel',
      'uf': 'PR',
      'cep': '85800000',
    };

    Map<String, Object?> corpoCriacao({
      Map<String, Object?> extra = const {},
    }) => {
      'cpf': '52998224725',
      'senha': 'Senha#123',
      'nome': 'Professor Teste',
      'telefone': '11999998888',
      'email': 'professor@exemplo.com',
      ...extra,
    };

    Future<Map<String, dynamic>> lerJson(Response resposta) async =>
        jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;

    test('endereco completo chega ao service e responde 201', () async {
      final resposta = await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCriacao(extra: {'endereco': enderecoValido()}),
      );

      expect(resposta.statusCode, 201);
      expect(service.enderecoRecebido?.rua, 'Rua das Flores');
      expect(service.enderecoRecebido?.complemento, 'Apto 3');
      expect(service.enderecoRecebido?.cep, '85800000');
    });

    test('sem endereco, ou com endereco nulo, chega null ao service', () async {
      final ausente = await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCriacao(),
      );
      expect(ausente.statusCode, 201);
      expect(service.enderecoRecebido, isNull);

      final nulo = await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCriacao(extra: {'endereco': null}),
      );
      expect(nulo.statusCode, 201);
      expect(service.enderecoRecebido, isNull);
    });

    test('cep ou uf invalidos respondem 400 com o campo, sem chegar ao service', () async {
      final casos = <String, Map<String, Object?>>{
        'cep': {...enderecoValido(), 'cep': '85800-000'},
        'uf': {...enderecoValido(), 'uf': 'XX'},
      };

      for (final caso in casos.entries) {
        service.chamadas = 0;
        final resposta = await _requisitar(
          controller,
          'POST',
          '/professor',
          corpo: corpoCriacao(extra: {'endereco': caso.value}),
        );
        final json = await lerJson(resposta);

        expect(resposta.statusCode, 400, reason: caso.key);
        expect(json['codigo'], 'CAMPO_INVALIDO', reason: caso.key);
        expect(json['campo'], 'endereco.${caso.key}');
        expect(service.chamadas, 0);
      }
    });

    test('endereco sem rua responde 400 com o campo, sem chegar ao service', () async {
      final semRua = enderecoValido()..remove('rua');
      final resposta = await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCriacao(extra: {'endereco': semRua}),
      );
      final json = await lerJson(resposta);

      expect(resposta.statusCode, 400);
      expect(json['codigo'], 'CAMPO_OBRIGATORIO');
      expect(json['campo'], 'endereco.rua');
      expect(service.chamadas, 0);
    });

    test('id_endereco solto no POST responde 400 CAMPO_INVALIDO sem chegar ao service', () async {
      for (final valor in <Object?>[3, '3', null]) {
        service.chamadas = 0;
        final resposta = await _requisitar(
          controller,
          'POST',
          '/professor',
          corpo: corpoCriacao(extra: {'id_endereco': valor}),
        );
        final json = await lerJson(resposta);

        expect(resposta.statusCode, 400, reason: 'valor: $valor');
        expect(json['codigo'], 'CAMPO_INVALIDO');
        expect(json['campo'], 'id_endereco');
        expect(service.chamadas, 0);
      }
    });

    test('PATCH com endereco valido chega ao service e responde 200', () async {
      await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCriacao(),
      );

      final resposta = await _requisitar(
        controller,
        'PATCH',
        '/professor/1',
        corpo: {'endereco': enderecoValido()},
      );

      expect(resposta.statusCode, 200);
      expect(service.enderecoAtualizacao?.rua, 'Rua das Flores');
    });

    test('PATCH com endereco invalido responde 400 com o campo e nao muda o endereco', () async {
      await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCriacao(),
      );
      service.chamadas = 0;

      final resposta = await _requisitar(
        controller,
        'PATCH',
        '/professor/1',
        corpo: {
          'endereco': {...enderecoValido(), 'uf': 'XX'},
        },
      );
      final json = await lerJson(resposta);

      expect(resposta.statusCode, 400);
      expect(json['codigo'], 'CAMPO_INVALIDO');
      expect(json['campo'], 'endereco.uf');
      expect(service.chamadas, 0);
      expect(service.enderecoAtualizacao, isNull);
    });

    test('PATCH recusa id_endereco e endereco nulo sem chegar ao service', () async {
      await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCriacao(),
      );

      for (final corpo in <Map<String, Object?>>[
        {'id_endereco': 3},
        {'endereco': null},
      ]) {
        service.chamadas = 0;
        final resposta = await _requisitar(
          controller,
          'PATCH',
          '/professor/1',
          corpo: corpo,
        );

        expect(resposta.statusCode, 400, reason: '$corpo');
        expect(service.chamadas, 0, reason: '$corpo');
      }
    });

    test('PATCH de nao admin com endereco responde 403 sem ler o corpo', () async {
      await _requisitar(
        controller,
        'POST',
        '/professor',
        corpo: corpoCriacao(),
      );
      service.chamadas = 0;

      final resposta = await _requisitar(
        controller,
        'PATCH',
        '/professor/1',
        corpo: {
          'endereco': {...enderecoValido(), 'uf': 'XX'},
        },
        identidade: const Identidade(id: 3, papel: Papel.aluno),
      );
      final json = await lerJson(resposta);

      expect(resposta.statusCode, 403);
      expect(json['codigo'], 'ACESSO_NEGADO');
      expect(service.chamadas, 0);
    });
  });
}
