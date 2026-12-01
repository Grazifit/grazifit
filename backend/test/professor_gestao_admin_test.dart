import 'dart:convert';

import 'package:drift_postgres/drift_postgres.dart' show PgDate;
import 'package:grazifit_backend/database/database.dart';
import 'package:grazifit_backend/features/pessoas/professor/professor_controller.dart';
import 'package:grazifit_backend/features/pessoas/professor/professor_service.dart';
import 'package:grazifit_backend/shared/autorizacao/identidade.dart';
import 'package:grazifit_backend/shared/erros/professor_exception.dart';
import 'package:grazifit_backend/shared/erros/tradutor_erro_banco.dart';
import 'package:grazifit_backend/shared/middleware/error_handler.dart';
import 'package:grazifit_backend/shared/middleware/identidade_middleware.dart';
import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

const _admin = Identidade(id: 7, papel: Papel.admin);
const _aluno = Identidade(id: 3, papel: Papel.aluno);
const _professor = Identidade(id: 2, papel: Papel.professor);

ProfessorData _professor1({int? idEndereco}) => ProfessorData(
  dataCadastro: PgDate.fromDateTime(DateTime(2025, 3, 12)),
  idProfessor: 1,
  idAdminCriador: 7,
  idEndereco: idEndereco,
  cpf: '52998224725',
  senhaHash: 'hash-secreto-do-professor',
  nome: 'Professor Teste',
  telefone: '11999998888',
  email: 'professor@exemplo.com',
  status: true,
);

EnderecoData _enderecoBanco({int id = 9}) => EnderecoData(
  idEndereco: id,
  rua: 'Rua das Flores',
  numero: '100',
  complemento: null,
  bairro: 'Centro',
  cidade: 'Cascavel',
  uf: 'PR',
  cep: '85800000',
  pais: 'Brasil',
);

Map<String, dynamic> _enderecoValido() => {
  'rua': 'Rua das Flores',
  'numero': '100',
  'complemento': 'Casa 2',
  'bairro': 'Centro',
  'cidade': 'Cascavel',
  'uf': 'PR',
  'cep': '85800000',
};

Map<String, dynamic> _corpoCriacao({Map<String, dynamic>? endereco}) => {
  'cpf': '52998224725',
  'senha': 'Senha#123',
  'nome': 'Professor Teste',
  'telefone': '11999998888',
  'email': 'professor@exemplo.com',
  'endereco': ?endereco,
};

/// Fake do service que aplica o mesmo `exigirAdmin` do real e guarda o que
/// chegou para a asserção.
class _ServicoGestao implements ProfessorService {
  final Map<int, ProfessorData> professores = {};
  final Map<int, EnderecoData> enderecos = {};
  int chamadas = 0;
  EnderecoDto? enderecoAtualizacao;
  String? senhaRecebida;
  int? idSenhaRecebida;
  int? idDeletado;

  ProfessorData _achar(Identidade identidade, int idProfessor, {bool proprio = false}) {
    chamadas++;
    if (!proprio) exigirAdmin(identidade);
    final professor = professores[idProfessor];
    if (professor == null) throw const ProfessorNotFoundException();
    return professor;
  }

  @override
  Future<({ProfessorData professor, EnderecoData? endereco})> buscarCadastro(
    Identidade identidade,
    int idProfessor,
  ) async {
    final professor = _achar(identidade, idProfessor, proprio: true);
    final idEndereco = professor.idEndereco;
    return (
      professor: professor,
      endereco: idEndereco == null ? null : enderecos[idEndereco],
    );
  }

  @override
  Future<ProfessorData> buscarPorId(
    Identidade identidade,
    int idProfessor,
  ) async => _achar(identidade, idProfessor);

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
  }) async {
    final anterior = _achar(identidade, idProfessor, proprio: true);
    enderecoAtualizacao = endereco;
    return professores[idProfessor] = ProfessorData(
      dataCadastro: PgDate.fromDateTime(DateTime(2025, 3, 12)),
      idProfessor: anterior.idProfessor,
      idAdminCriador: anterior.idAdminCriador,
      idEndereco: anterior.idEndereco,
      cpf: anterior.cpf,
      senhaHash: anterior.senhaHash,
      nome: nome ?? anterior.nome,
      telefone: telefone ?? anterior.telefone,
      email: email ?? anterior.email,
      status: status ?? anterior.status,
    );
  }

  @override
  Future<void> redefinirSenha(
    Identidade identidade,
    int idProfessor, {
    required String senha,
  }) async {
    _achar(identidade, idProfessor);
    senhaRecebida = senha;
    idSenhaRecebida = idProfessor;
  }

  @override
  Future<void> deletar(Identidade identidade, int idProfessor) async {
    _achar(identidade, idProfessor);
    idDeletado = idProfessor;
    professores.remove(idProfessor);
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
  }) => throw UnsupportedError('fora do escopo deste teste');

  @override
  Future<({List<ProfessorData> itens, int total})> buscarProfessores(
    Identidade identidade, {
    required int limit,
    required int offset,
    bool? ativo,
  }) => throw UnsupportedError('fora do escopo deste teste');
}

/// Mesmo pipeline do servidor: o errorHandler traduz exceção de endereço.
Future<Response> _requisitar(
  ProfessorController controller,
  String metodo,
  String caminho, {
  Object? corpo,
  Identidade? identidade = _admin,
}) {
  final handler = const Pipeline()
      .addMiddleware(errorHandler())
      .addHandler(controller.router.call);
  return Future.sync(
    () => handler(
      Request(
        metodo,
        Uri.parse('http://localhost$caminho'),
        body: corpo == null ? null : jsonEncode(corpo),
        headers: {'Content-Type': 'application/json'},
        context: {chaveIdentidadeContexto: ?identidade},
      ),
    ),
  );
}

Future<Map<String, dynamic>> _lerJson(Response r) async =>
    jsonDecode(await r.readAsString()) as Map<String, dynamic>;

void main() {
  late _ServicoGestao service;
  late ProfessorController controller;

  setUp(() {
    service = _ServicoGestao();
    controller = ProfessorController(service);
  });

  group('leitura do professor pelo admin', () {
    test('GET traz cpf e endereco e nunca o hash', () async {
      service.professores[1] = _professor1(idEndereco: 9);
      service.enderecos[9] = _enderecoBanco();

      final resposta = await _requisitar(controller, 'GET', '/professor/1');
      final corpo = await resposta.readAsString();
      final json = jsonDecode(corpo) as Map<String, dynamic>;

      expect(resposta.statusCode, 200);
      expect(json['cpf'], '52998224725');
      expect(json['endereco'], {
        'rua': 'Rua das Flores',
        'numero': '100',
        'bairro': 'Centro',
        'cidade': 'Cascavel',
        'uf': 'PR',
        'cep': '85800000',
        'pais': 'Brasil',
      });
      expect(json, isNot(contains('senha_hash')));
      expect(json, isNot(contains('senha')));
      expect(corpo, isNot(contains('hash-secreto-do-professor')));
    });

    test('GET de professor sem endereco devolve endereco nulo', () async {
      service.professores[1] = _professor1();

      final resposta = await _requisitar(controller, 'GET', '/professor/1');
      final json = await _lerJson(resposta);

      expect(resposta.statusCode, 200);
      expect(json.containsKey('endereco'), isTrue);
      expect(json['endereco'], isNull);
    });

    test('aluno e professor recebem 403 ACESSO_NEGADO', () async {
      service.professores[1] = _professor1(idEndereco: 9);
      service.enderecos[9] = _enderecoBanco();

      for (final identidade in [_aluno, _professor]) {
        final resposta = await _requisitar(
          controller,
          'GET',
          '/professor/1',
          identidade: identidade,
        );
        final json = await _lerJson(resposta);

        expect(resposta.statusCode, 403, reason: '${identidade.papel}');
        expect(json['codigo'], 'ACESSO_NEGADO');
        expect(json, isNot(contains('cpf')));
      }
    });

    test('GET sem token responde 401 TOKEN_INVALIDO', () async {
      service.professores[1] = _professor1();

      final resposta = await _requisitar(
        controller,
        'GET',
        '/professor/1',
        identidade: null,
      );

      expect(resposta.statusCode, 401);
      expect((await _lerJson(resposta))['codigo'], 'TOKEN_INVALIDO');
    });
  });

  test('professor abre o próprio cadastro e só pode salvar nome, telefone e endereço', () async {
    const titular = Identidade(id: 1, papel: Papel.professor);
    service.professores[1] = _professor1(idEndereco: 9);
    service.enderecos[9] = _enderecoBanco();
    final leitura = await _requisitar(controller, 'GET', '/professor/1', identidade: titular);
    expect(leitura.statusCode, 200);
    final perfil = await _lerJson(leitura);
    expect(perfil['cpf'], '52998224725');
    expect((perfil['endereco'] as Map)['rua'], 'Rua das Flores');
    expect(perfil.containsKey('senha_hash'), isFalse);

    final edicao = await _requisitar(
      controller, 'PATCH', '/professor/1', identidade: titular,
      corpo: {'nome': 'Carla Atualizada', 'endereco': _enderecoValido()},
    );
    expect(edicao.statusCode, 200);
    expect((await _lerJson(edicao))['nome'], 'Carla Atualizada');
    expect(service.enderecoAtualizacao?.rua, 'Rua das Flores');

    for (final campo in ['cpf', 'email', 'senha', 'status', 'id_endereco']) {
      final negado = await _requisitar(
        controller, 'PATCH', '/professor/1', identidade: titular,
        corpo: {campo: null},
      );
      expect(negado.statusCode, 403, reason: campo);
    }
    final outro = await _requisitar(
      controller, 'PATCH', '/professor/1', identidade: _professor,
      corpo: {'nome': 'Outro'},
    );
    expect(outro.statusCode, 403);
    expect(service.chamadas, 2);
  });

  group('edicao do endereco pelo admin', () {
    test('PATCH com endereco grava e devolve o professor sem CPF', () async {
      service.professores[1] = _professor1();

      final resposta = await _requisitar(
        controller,
        'PATCH',
        '/professor/1',
        corpo: {'endereco': _enderecoValido()},
      );
      final json = await _lerJson(resposta);

      expect(resposta.statusCode, 200);
      expect(service.enderecoAtualizacao?.rua, 'Rua das Flores');
      expect(json['id_professor'], 1);
      expect(json, isNot(contains('cpf')));
      expect(json, isNot(contains('senha_hash')));
    });

    test(
      'endereco invalido tem o mesmo codigo e campo no POST e no PATCH',
      () async {
        service.professores[1] = _professor1();
        final invalido = {..._enderecoValido(), 'uf': 'XX'};

        final criacao = await _requisitar(
          controller,
          'POST',
          '/professor',
          corpo: _corpoCriacao(endereco: invalido),
        );
        final atualizacao = await _requisitar(
          controller,
          'PATCH',
          '/professor/1',
          corpo: {'endereco': invalido},
        );

        final jsonCriacao = await _lerJson(criacao);
        final jsonAtualizacao = await _lerJson(atualizacao);
        expect(criacao.statusCode, 400);
        expect(atualizacao.statusCode, 400);
        expect(jsonAtualizacao['codigo'], 'CAMPO_INVALIDO');
        expect(jsonAtualizacao['campo'], 'endereco.uf');
        expect(jsonAtualizacao, jsonCriacao);
        expect(service.enderecoAtualizacao, isNull);
      },
    );
  });

  group('redefinicao de senha pelo admin', () {
    test(
      'PATCH /senha valida responde 204 sem corpo e passa ao service',
      () async {
        service.professores[1] = _professor1();

        final resposta = await _requisitar(
          controller,
          'PATCH',
          '/professor/1/senha',
          corpo: {'senha': 'Senha#123'},
        );

        expect(resposta.statusCode, 204);
        expect(await resposta.readAsString(), isEmpty);
        expect(service.senhaRecebida, 'Senha#123');
        expect(service.idSenhaRecebida, 1);
      },
    );

    test('limites de 8 e 12 caracteres sao aceitos', () async {
      service.professores[1] = _professor1();

      for (final senha in ['Senha#12', 'Senha#123456']) {
        final resposta = await _requisitar(
          controller,
          'PATCH',
          '/professor/1/senha',
          corpo: {'senha': senha},
        );
        expect(resposta.statusCode, 204, reason: senha);
        expect(service.senhaRecebida, senha);
      }
    });

    test('senha fora da regra recusada com CAMPO_INVALIDO no campo senha, sem ecoar a senha', () async {
      service.professores[1] = _professor1();
      const recusadas = ['Ab#1', 'Senha#1234567', 'senha#1234', 'Senha12345'];

      for (final senha in recusadas) {
        service.chamadas = 0;
        final resposta = await _requisitar(
          controller,
          'PATCH',
          '/professor/1/senha',
          corpo: {'senha': senha},
        );
        final corpo = await resposta.readAsString();
        final json = jsonDecode(corpo) as Map<String, dynamic>;

        expect(resposta.statusCode, 400, reason: senha);
        expect(json['codigo'], 'CAMPO_INVALIDO', reason: senha);
        expect(json['campo'], 'senha', reason: senha);
        expect(corpo, isNot(contains(senha)), reason: senha);
        expect(service.chamadas, 0, reason: senha);
      }
      expect(service.senhaRecebida, isNull);
    });

    test('corpo com campo alem de senha recusa sem chamar o service', () async {
      service.professores[1] = _professor1();
      const extras = <String, Object?>{
        'nome': 'Outro',
        'status': false,
        'endereco': {'rua': 'x'},
      };

      for (final entrada in extras.entries) {
        service.chamadas = 0;
        final resposta = await _requisitar(
          controller,
          'PATCH',
          '/professor/1/senha',
          corpo: {'senha': 'Senha#123', entrada.key: entrada.value},
        );
        final json = await _lerJson(resposta);

        expect(resposta.statusCode, 400, reason: entrada.key);
        expect(json['codigo'], 'CAMPO_INVALIDO', reason: entrada.key);
        expect(json['campo'], entrada.key, reason: entrada.key);
        expect(service.chamadas, 0, reason: entrada.key);
      }
    });

    test(
      'sem senha responde CAMPO_OBRIGATORIO; em branco ou nao texto, CAMPO_INVALIDO',
      () async {
        service.professores[1] = _professor1();

        final casos = <(Map<String, Object?>, String)>[
          ({}, 'CAMPO_OBRIGATORIO'),
          ({'senha': '   '}, 'CAMPO_INVALIDO'),
          ({'senha': 123}, 'CAMPO_INVALIDO'),
        ];
        for (final (corpo, codigo) in casos) {
          final resposta = await _requisitar(
            controller,
            'PATCH',
            '/professor/1/senha',
            corpo: corpo,
          );
          final json = await _lerJson(resposta);

          expect(resposta.statusCode, 400, reason: '$corpo');
          expect(json['codigo'], codigo, reason: '$corpo');
          expect(json['campo'], 'senha', reason: '$corpo');
        }
        expect(service.chamadas, 0);
      },
    );

    test('corpo que nao e objeto responde 400 JSON_INVALIDO', () async {
      service.professores[1] = _professor1();

      final resposta = await _requisitar(
        controller,
        'PATCH',
        '/professor/1/senha',
        corpo: ['Senha#123'],
      );

      expect(resposta.statusCode, 400);
      expect((await _lerJson(resposta))['codigo'], 'JSON_INVALIDO');
    });

    test('id inexistente responde 404 PROFESSOR_NAO_ENCONTRADO', () async {
      final resposta = await _requisitar(
        controller,
        'PATCH',
        '/professor/99/senha',
        corpo: {'senha': 'Senha#123'},
      );

      expect(resposta.statusCode, 404);
      expect((await _lerJson(resposta))['codigo'], 'PROFESSOR_NAO_ENCONTRADO');
    });

    test('aluno e professor recebem 403 sem chamar o service', () async {
      service.professores[1] = _professor1();

      for (final identidade in [_aluno, _professor]) {
        final resposta = await _requisitar(
          controller,
          'PATCH',
          '/professor/1/senha',
          corpo: {'senha': 'Senha#123'},
          identidade: identidade,
        );

        expect(resposta.statusCode, 403, reason: '${identidade.papel}');
        expect((await _lerJson(resposta))['codigo'], 'ACESSO_NEGADO');
      }
      expect(service.chamadas, 0);
      expect(service.senhaRecebida, isNull);
    });

    test('sem token responde 401 TOKEN_INVALIDO', () async {
      final resposta = await _requisitar(
        controller,
        'PATCH',
        '/professor/1/senha',
        corpo: {'senha': 'Senha#123'},
        identidade: null,
      );

      expect(resposta.statusCode, 401);
      expect((await _lerJson(resposta))['codigo'], 'TOKEN_INVALIDO');
    });
  });

  group('situacao e exclusao pelo admin', () {
    test('PATCH status inativa e reativa, devolvendo o professor', () async {
      service.professores[1] = _professor1();

      final inativo = await _requisitar(
        controller,
        'PATCH',
        '/professor/1',
        corpo: {'status': false},
      );
      expect(inativo.statusCode, 200);
      expect((await _lerJson(inativo))['status'], isFalse);

      final ativo = await _requisitar(
        controller,
        'PATCH',
        '/professor/1',
        corpo: {'status': true},
      );
      expect(ativo.statusCode, 200);
      expect((await _lerJson(ativo))['status'], isTrue);
    });

    test('PATCH de aluno com status recebe 403', () async {
      service.professores[1] = _professor1();

      final resposta = await _requisitar(
        controller,
        'PATCH',
        '/professor/1',
        corpo: {'status': false},
        identidade: _aluno,
      );

      expect(resposta.statusCode, 403);
      expect(service.professores[1]?.status, isTrue);
    });

    test('DELETE de professor pelo admin responde 204', () async {
      service.professores[1] = _professor1();

      final resposta = await _requisitar(controller, 'DELETE', '/professor/1');

      expect(resposta.statusCode, 204);
      expect(service.idDeletado, 1);
    });

    test(
      'DELETE de aluno e de professor recebe 403 e nada e apagado',
      () async {
        service.professores[1] = _professor1();

        for (final identidade in [_aluno, _professor]) {
          final resposta = await _requisitar(
            controller,
            'DELETE',
            '/professor/1',
            identidade: identidade,
          );
          expect(resposta.statusCode, 403, reason: '${identidade.papel}');
        }
        expect(service.idDeletado, isNull);
        expect(service.professores.containsKey(1), isTrue);
      },
    );

    test('DELETE sem token responde 401', () async {
      final resposta = await _requisitar(
        controller,
        'DELETE',
        '/professor/1',
        identidade: null,
      );
      expect(resposta.statusCode, 401);
    });

    test(
      'registro com historico mapeia para REGISTRO_EM_USO com status 409',
      () {
        // O erro 23001 de `fk_aula_professor` vira 409 no controller. A falha
        // real vem do banco (professor_repository_test).
        final codigo = traduzirCodigoBanco(
          sqlstate: '23001',
          nomeConstraint: 'fk_aula_professor',
        );
        expect(codigo, CodigoErro.registroEmUso);
      },
    );
  });
}
