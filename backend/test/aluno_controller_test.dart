import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show DriftWrappedException;
import 'package:drift_postgres/drift_postgres.dart' show PgDate;
import 'package:grazifit_backend/database/database.dart';
import 'package:grazifit_backend/features/pessoas/aluno/aluno_controller.dart';
import 'package:grazifit_backend/shared/erros/aluno_exception.dart';
import 'package:grazifit_backend/features/pessoas/aluno/aluno_service.dart';
import 'package:grazifit_backend/shared/autorizacao/identidade.dart';
import 'package:grazifit_backend/shared/middleware/error_handler.dart';
import 'package:grazifit_backend/shared/middleware/identidade_middleware.dart';
import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

/// Service falso — o controller e testado sozinho, sem service, sem
/// repository, sem banco e sem servidor HTTP.
///
/// `implements` em vez de `extends` de proposito: assim nao e preciso
/// construir um `AlunoRepository`, que exigiria um `GraziDatabase`.
class _ServicoFalso implements AlunoService {
  /// Quando preenchido, `criar` e `atualizar` lancam este erro — simula a
  /// recusa de regra do service.
  Object? erroDoServico;

  /// A data que o controller entregou, ou nulo se ele recusou antes.
  DateTime? dataRecebida;
  bool chamado = false;
  Identidade? identidadeRecebida;

  /// O endereco que o controller entregou ao `criar`.
  EnderecoDto? enderecoRecebido;

  @override
  String Function(String senha) get hash =>
      (s) => 'hash-falso';

  @override
  Future<AlunoData> criar({
    required Identidade identidade,
    required String cpf,
    required String senha,
    required String nome,
    required DateTime dataNascimento,
    required String telefone,
    required String email,
    int? idAdminCriador,
    EnderecoDto? endereco,
  }) async {
    chamado = true;
    identidadeRecebida = identidade;
    dataRecebida = dataNascimento;
    enderecoRecebido = endereco;
    if (erroDoServico != null) throw erroDoServico!;

    return AlunoData(
      idAluno: 1,
      cpf: cpf,
      senhaHash: 'hash-falso',
      nome: nome,
      dataNascimento: PgDate.fromDateTime(dataNascimento),
      telefone: telefone,
      email: email,
      status: true,
      dataCadastro: PgDate.fromDateTime(DateTime.now()),
    );
  }

  /// Alunos que a busca encontra, por id.
  final Map<int, AlunoData> existentes = {};

  @override
  Future<AlunoData> buscarAlunoPorId(
    int idAluno, {
    required Identidade identidade,
  }) async {
    identidadeRecebida = identidade;
    final aluno = existentes[idAluno];
    if (aluno == null) throw const AlunoNotFoundException();
    return aluno;
  }

  /// Endereco que o perfil proprio devolve; nulo quando o aluno nao tem.
  EnderecoData? enderecoDoPerfil;

  @override
  Future<({AlunoData aluno, EnderecoData? endereco})> buscarPerfilProprio(
    int idAluno, {
    required Identidade identidade,
  }) async {
    final aluno = await buscarAlunoPorId(idAluno, identidade: identidade);
    return (aluno: aluno, endereco: enderecoDoPerfil);
  }

  /// Quantas vezes o GET do admin pediu o cadastro.
  int cadastrosLidos = 0;

  @override
  Future<({AlunoData aluno, EnderecoData? endereco})> buscarCadastro(
    int idAluno, {
    required Identidade identidade,
  }) async {
    cadastrosLidos++;
    final aluno = await buscarAlunoPorId(idAluno, identidade: identidade);
    return (aluno: aluno, endereco: enderecoDoPerfil);
  }

  /// A senha que o controller entregou, ou nulo se recusou antes.
  String? senhaRecebida;

  @override
  Future<void> redefinirSenha(
    int idAluno, {
    required Identidade identidade,
    required String senha,
  }) async {
    identidadeRecebida = identidade;
    senhaRecebida = senha;
    if (erroDoServico != null) throw erroDoServico!;
    if (!existentes.containsKey(idAluno)) throw const AlunoNotFoundException();
  }

  /// Quando verdadeiro, a listagem estoura com um erro inesperado.
  bool falhar = false;

  /// O que o controller pediu na ultima listagem, ou nulo se recusou antes.
  ({int limit, int offset})? paginaPedida;

  /// Filtro de situacao pedido na ultima listagem (nulo = sem filtro).
  bool? filtroAtivoPedido;

  @override
  Future<({List<AlunoData> itens, int total, Map<int, String> professores})>
  buscarAlunos({
    required Identidade identidade,
    required int limit,
    required int offset,
    bool? ativo,
  }) async {
    identidadeRecebida = identidade;
    if (falhar) throw StateError('falha simulada');
    paginaPedida = (limit: limit, offset: offset);
    filtroAtivoPedido = ativo;
    final todos = existentes.values
        .where((a) => ativo == null || a.status == ativo)
        .toList();
    return (
      itens: todos.skip(offset).take(limit).toList(),
      total: todos.length,
      professores: professoresAtivos,
    );
  }

  /// Nome do professor com vinculo ativo, por aluno, devolvido na listagem.
  Map<int, String> professoresAtivos = {};

  /// O que o controller entregou ao `atualizar`, ou nulo se recusou antes.
  Map<String, Object?>? atualizacaoRecebida;

  /// O status que o controller entregou, ou nulo se recusou antes.
  bool? statusRecebido;

  /// Ids excluidos.
  final List<int> excluidos = [];

  /// O endereco que o controller entregou ao `atualizar`.
  EnderecoDto? enderecoAtualizado;

  /// O pedido de remocao do endereco que o controller entregou ao `atualizar`.
  bool? removerEnderecoRecebido;

  /// Saude que o controller entregou ao `atualizar`; nulo = nao veio.
  String? restricaoRecebida;
  String? observacaoRecebida;

  /// CPF e nascimento que o controller entregou ao `atualizar`.
  String? cpfRecebido;
  DateTime? nascimentoRecebido;

  @override
  Future<AlunoData> atualizar(
    int idAluno, {
    required Identidade identidade,
    String? nome,
    String? telefone,
    String? email,
    String? cpf,
    DateTime? dataNascimento,
    EnderecoDto? endereco,
    bool removerEndereco = false,
    String? restricaoMedica,
    String? observacaoSaude,
  }) async {
    identidadeRecebida = identidade;
    atualizacaoRecebida = {'nome': nome, 'telefone': telefone, 'email': email};
    cpfRecebido = cpf;
    nascimentoRecebido = dataNascimento;
    enderecoAtualizado = endereco;
    removerEnderecoRecebido = removerEndereco;
    restricaoRecebida = restricaoMedica;
    observacaoRecebida = observacaoSaude;
    if (erroDoServico != null) throw erroDoServico!;
    final atual = existentes[idAluno];
    if (atual == null) throw const AlunoNotFoundException();
    return atual.copyWith(
      nome: nome ?? atual.nome,
      telefone: telefone ?? atual.telefone,
      email: email ?? atual.email,
    );
  }

  @override
  Future<void> alterarStatus(
    int idAluno, {
    required Identidade identidade,
    required bool status,
  }) async {
    identidadeRecebida = identidade;
    statusRecebido = status;
    if (!existentes.containsKey(idAluno)) throw const AlunoNotFoundException();
  }

  @override
  Future<void> excluir(int idAluno, {required Identidade identidade}) async {
    identidadeRecebida = identidade;
    if (existentes.remove(idAluno) == null) {
      throw const AlunoNotFoundException();
    }
    excluidos.add(idAluno);
  }
}

AlunoData _alunoExistente(int idAluno, {int? idEndereco}) => AlunoData(
  idAluno: idAluno,
  idEndereco: idEndereco,
  cpf: cpfValido,
  senhaHash: 'hash-falso',
  nome: 'Aluno $idAluno',
  dataNascimento: PgDate.fromDateTime(DateTime(1995, 3, 20)),
  telefone: '11999998888',
  email: 'aluno$idAluno@exemplo.com',
  restricaoMedica: 'Hipertensao',
  status: true,
  dataCadastro: PgDate.fromDateTime(DateTime(2025, 3, 12)),
);

EnderecoData _enderecoFalso() => EnderecoData(
  idEndereco: 3,
  rua: 'Rua das Flores',
  numero: '10',
  complemento: null,
  bairro: 'Centro',
  cidade: 'Cascavel',
  uf: 'PR',
  cep: '85800000',
  pais: 'Brasil',
);

/// Roteia pelo errorHandler, como no servidor: exceções de endereço viram 400.
Future<Response> Function(Request) _comErrorHandler(Handler roteador) {
  final handler = const Pipeline()
      .addMiddleware(errorHandler())
      .addHandler(roteador);
  return (request) async => handler(request);
}

/// Todo erro sai no envelope `{ codigo, mensagem, campo? }`. Casa
/// pelo codigo e pelo campo, nunca pelo texto da mensagem.
Future<void> _esperaEnvelope(
  Response resposta,
  int status,
  String codigo, {
  String? campo,
}) async {
  expect(resposta.statusCode, status);
  final corpo =
      jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
  expect(corpo['codigo'], codigo);
  expect(corpo['mensagem'], isA<String>());
  expect(corpo['campo'], campo);
  expect(corpo.containsKey('erro'), isFalse, reason: 'formato antigo');
}

Future<Response> _get(
  AlunoController controller,
  String caminho, {
  Identidade identidade = const Identidade(id: 1, papel: Papel.admin),
}) {
  return _comErrorHandler(controller.router.call)(
    Request(
      'GET',
      Uri.parse('http://localhost$caminho'),
      context: {chaveIdentidadeContexto: identidade},
    ),
  );
}

const cpfValido = '52998224725';

/// Erro com o texto que um `ServerException` imprimiria: traz o CPF no
/// `detail`, como uma violacao de unicidade.
class _ErroComDetalhe implements Exception {
  final String detalhe;
  _ErroComDetalhe(this.detalhe);

  @override
  String toString() => 'ServerException 23505 detail: $detalhe';
}

/// Monta o corpo completo, trocando so o que o teste quer variar.
String _corpo({String? dataNascimento = '1995-03-20'}) {
  return jsonEncode({
    'cpf': cpfValido,
    'senha': 'Senhaboa1#',
    'nome': 'Aluno Teste',
    'telefone': '11999998888',
    'email': 'aluno@exemplo.com',
    'data_nascimento': ?dataNascimento,
  });
}

Future<Response> _post(AlunoController controller, String corpo) {
  return _comErrorHandler(controller.router.call)(
    Request(
      'POST',
      Uri.parse('http://localhost/aluno'),
      body: corpo,
      headers: {'Content-Type': 'application/json'},
      context: {
        chaveIdentidadeContexto: const Identidade(id: 1, papel: Papel.admin),
      },
    ),
  );
}

String _corpoCom(Map<String, Object?> troca) =>
    jsonEncode({...jsonDecode(_corpo()) as Map<String, dynamic>, ...troca});

Future<Response> _postComo(
  AlunoController controller,
  String corpo,
  Identidade identidade,
) => _comErrorHandler(controller.router.call)(
  Request(
    'POST',
    Uri.parse('http://localhost/aluno'),
    body: corpo,
    headers: {'Content-Type': 'application/json'},
    context: {chaveIdentidadeContexto: identidade},
  ),
);

Future<Response> _patchAluno(
  AlunoController controller,
  String caminho,
  Object corpo, {
  Identidade identidade = const Identidade(id: 1, papel: Papel.admin),
}) => _comErrorHandler(controller.router.call)(
  Request(
    'PATCH',
    Uri.parse('http://localhost$caminho'),
    body: jsonEncode(corpo),
    headers: {'Content-Type': 'application/json'},
    context: {chaveIdentidadeContexto: identidade},
  ),
);

void main() {
  late _ServicoFalso servico;
  late AlunoController controller;

  setUp(() {
    servico = _ServicoFalso();
    controller = AlunoController(servico);
  });

  test('encaminha a identidade autenticada nas rotas de leitura', () async {
    const aluno = Identidade(id: 7, papel: Papel.aluno);
    servico.existentes[7] = _alunoExistente(7);

    expect(
      (await _get(controller, '/aluno/7', identidade: aluno)).statusCode,
      200,
    );
    expect(servico.identidadeRecebida, same(aluno));
  });

  group('log de erro interno nao traz CPF nem detail', () {
    test('a saida do log tem so o rotulo, sem CPF nem detail', () async {
      const detalhe = 'Key (cpf)=($cpfValido) already exists.';
      servico.erroDoServico = DriftWrappedException(
        message: 'falha simulada',
        cause: _ErroComDetalhe(detalhe),
      );

      final linhas = <String>[];
      final resposta = await runZoned(
        () => _post(controller, _corpo()),
        zoneSpecification: ZoneSpecification(
          print: (self, pai, zona, linha) => linhas.add(linha),
        ),
      );

      expect(resposta.statusCode, 500);
      final saida = linhas.join('\n');
      expect(saida, contains('Erro em /aluno'));
      expect(saida, isNot(contains(cpfValido)));
      expect(saida, isNot(contains('already exists')));
      expect(saida, isNot(contains('detail')));
    });
  });

  group('data_nascimento aceita AAAA-MM-DD e nada mais', () {
    test('a forma do contrato passa e chega intacta ao service', () async {
      final resposta = await _post(controller, _corpo());

      expect(resposta.statusCode, 201);
      expect(servico.dataRecebida, DateTime(1995, 3, 20));
    });

    // Todas estas o `DateTime.tryParse` sozinho aceitaria. As tres ultimas
    // sao o caso perigoso: `PgDate.fromDateTime` le o dia do `DateTime` ja
    // convertido para UTC, entao um offset gravaria data diferente da
    // enviada.
    for (final bruta in const [
      '19950320',
      '1995-03-20T10:30:00',
      '1995-03-20T10:30:00Z',
      '1995-03-20 10:30:00',
      '1995-03-20T02:00:00+05:00',
      '1995-03-20T22:00:00-05:00',
    ]) {
      test('recusa "$bruta" — tem hora, fuso ou forma compacta', () async {
        final resposta = await _post(controller, _corpo(dataNascimento: bruta));

        await _esperaEnvelope(
          resposta,
          400,
          'CAMPO_INVALIDO',
          campo: 'data_nascimento',
        );
        expect(servico.chamado, isFalse, reason: 'nao pode chegar ao service');
      });
    }

    // O regex sozinho nao pega nenhuma destas: todas casam com
    // `\d{4}-\d{2}-\d{2}`. `DateTime.tryParse` faz rollover e devolve uma
    // data valida — 2025-02-30 vira 2025-03-02. So o round-trip pega.
    for (final inexistente in const [
      '2025-02-30',
      '2025-13-01',
      '2025-04-31',
      '2025-00-10',
      '2023-02-29',
    ]) {
      test(
        'recusa "$inexistente" — data que nao existe no calendario',
        () async {
          final resposta = await _post(
            controller,
            _corpo(dataNascimento: inexistente),
          );

          await _esperaEnvelope(
            resposta,
            400,
            'CAMPO_INVALIDO',
            campo: 'data_nascimento',
          );
          expect(
            servico.chamado,
            isFalse,
            reason: 'rollover silencioso gravaria outro dia',
          );
        },
      );
    }

    test('2024-02-29 passa — 2024 e bissexto', () async {
      final resposta = await _post(
        controller,
        _corpo(dataNascimento: '2024-02-29'),
      );

      expect(resposta.statusCode, 201);
      expect(servico.dataRecebida, DateTime(2024, 2, 29));
    });

    for (final malformada in const ['1995-3-20', '20/03/1995', 'ontem', '']) {
      test('recusa "$malformada"', () async {
        final resposta = await _post(
          controller,
          _corpo(dataNascimento: malformada),
        );

        // Em branco conta como ausente: e o `_texto` do controller.
        await _esperaEnvelope(
          resposta,
          400,
          malformada.isEmpty ? 'CAMPO_OBRIGATORIO' : 'CAMPO_INVALIDO',
          campo: 'data_nascimento',
        );
        expect(servico.chamado, isFalse);
      });
    }
  });

  group('demais erros de forma', () {
    test('campo obrigatorio ausente', () async {
      final resposta = await _post(controller, _corpo(dataNascimento: null));

      await _esperaEnvelope(
        resposta,
        400,
        'CAMPO_OBRIGATORIO',
        campo: 'data_nascimento',
      );
      expect(servico.chamado, isFalse);
    });

    test('JSON malformado', () async {
      final resposta = await _post(controller, '{ isto nao e json');

      await _esperaEnvelope(resposta, 400, 'JSON_INVALIDO');
      expect(servico.chamado, isFalse);
    });

    test('senha fora de 8 a 12 caracteres', () async {
      final resposta = await _post(
        controller,
        jsonEncode({
          'cpf': cpfValido,
          'senha': 'curta',
          'nome': 'Aluno Teste',
          'telefone': '11999998888',
          'email': 'aluno@exemplo.com',
          'data_nascimento': '1995-03-20',
        }),
      );

      await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'senha');
      expect(servico.chamado, isFalse);
    });

    for (final recusada in const {
      'sem letra maiuscula': 'senhaboa1#',
      'sem caractere especial': 'Senhaboa12',
      'sete caracteres': 'Senha#1',
      'treze caracteres': 'Senhaboa123#x',
    }.entries) {
      test('senha ${recusada.key} recusada antes do service', () async {
        final resposta = await _post(
          controller,
          jsonEncode({
            'cpf': cpfValido,
            'senha': recusada.value,
            'nome': 'Aluno Teste',
            'telefone': '11999998888',
            'email': 'aluno@exemplo.com',
            'data_nascimento': '1995-03-20',
          }),
        );

        await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'senha');
        expect(servico.chamado, isFalse);
      });
    }

    test(
      'senhas de 8 e 12 caracteres com maiuscula e especial passam',
      () async {
        for (final valida in const ['Senha#12', 'Senhaboa12#x']) {
          final resposta = await _post(
            controller,
            jsonEncode({
              'cpf': cpfValido,
              'senha': valida,
              'nome': 'Aluno Teste',
              'telefone': '11999998888',
              'email': 'aluno@exemplo.com',
              'data_nascimento': '1995-03-20',
            }),
          );

          expect(resposta.statusCode, 201, reason: valida);
        }
      },
    );
  });

  group('resposta de sucesso', () {
    test('201 nao devolve campo clinico nem hash de senha', () async {
      final resposta = await _post(
        controller,
        jsonEncode({
          'cpf': cpfValido,
          'senha': 'Senhaboa1#',
          'nome': 'Aluno Teste',
          'telefone': '11999998888',
          'email': 'aluno@exemplo.com',
          'data_nascimento': '1995-03-20',
        }),
      );

      expect(resposta.statusCode, 201);

      final corpo =
          jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
      expect(
        corpo.keys,
        containsAll(['id_aluno', 'nome', 'email', 'telefone']),
      );
      expect(corpo.containsKey('restricao_medica'), isFalse);
      expect(corpo.containsKey('observacao_saude'), isFalse);
      expect(corpo.containsKey('senha_hash'), isFalse);
      expect(corpo.containsKey('cpf'), isFalse);
    });
  });

  group('POST /aluno — endereco e campos recusados', () {
    Map<String, dynamic> corpoBase() =>
        jsonDecode(_corpo()) as Map<String, dynamic>;

    Map<String, dynamic> endereco([Map<String, dynamic> troca = const {}]) => {
      'rua': 'Rua das Flores',
      'numero': '100',
      'complemento': 'Casa 2',
      'bairro': 'Centro',
      'cidade': 'Cascavel',
      'uf': 'PR',
      'cep': '85800000',
      ...troca,
    };

    test('endereco completo chega ao service e responde 201', () async {
      final resposta = await _post(
        controller,
        jsonEncode({...corpoBase(), 'endereco': endereco()}),
      );

      expect(resposta.statusCode, 201);
      expect(servico.enderecoRecebido, isNotNull);
      expect(servico.enderecoRecebido!.toJson(), endereco());
    });

    test('sem endereco chega null ao service e responde 201', () async {
      for (final corpo in [
        corpoBase(),
        {...corpoBase(), 'endereco': null},
      ]) {
        servico
          ..chamado = false
          ..enderecoRecebido = null;
        final resposta = await _post(controller, jsonEncode(corpo));

        expect(resposta.statusCode, 201);
        expect(servico.chamado, isTrue);
        expect(servico.enderecoRecebido, isNull);
      }
    });

    for (final (campo, valor) in [
      ('cep', '8580000'),
      ('cep', '858000000'),
      ('cep', '85800-000'),
      ('uf', 'pr'),
      ('uf', 'PRR'),
      ('uf', 'XX'),
    ]) {
      test(
        '$campo "$valor" fora do formato -> 400 CAMPO_INVALIDO endereco.$campo, '
        'sem chegar ao service',
        () async {
          final resposta = await _post(
            controller,
            jsonEncode({
              ...corpoBase(),
              'endereco': endereco({campo: valor}),
            }),
          );

          await _esperaEnvelope(
            resposta,
            400,
            'CAMPO_INVALIDO',
            campo: 'endereco.$campo',
          );
          expect(servico.chamado, isFalse);
        },
      );
    }

    test('endereco parcial -> 400 CAMPO_OBRIGATORIO', () async {
      final resposta = await _post(
        controller,
        jsonEncode({
          ...corpoBase(),
          'endereco': {'cep': '85800000'},
        }),
      );

      await _esperaEnvelope(
        resposta,
        400,
        'CAMPO_OBRIGATORIO',
        campo: 'endereco.rua',
      );
      expect(servico.chamado, isFalse);
    });

    test('endereco que nao e objeto -> 400 CAMPO_INVALIDO', () async {
      final resposta = await _post(
        controller,
        jsonEncode({...corpoBase(), 'endereco': 'Rua A, 100'}),
      );

      await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'endereco');
      expect(servico.chamado, isFalse);
    });

    for (final (chave, valor) in [
      ('restricao_medica', 'Hipertensao'),
      ('observacao_saude', 'Evitar impacto'),
      ('restricao_medica', null),
    ]) {
      test('admin envia "$chave" = ${jsonEncode(valor)} -> 403 ACESSO_NEGADO, '
          'sem chegar ao service', () async {
        final resposta = await _post(
          controller,
          jsonEncode({...corpoBase(), chave: valor}),
        );

        await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
        expect(servico.chamado, isFalse);
      });
    }

    for (final valor in [3, '3', null]) {
      test('id_endereco = ${jsonEncode(valor)} -> 400 CAMPO_INVALIDO, '
          'sem chegar ao service', () async {
        final resposta = await _post(
          controller,
          jsonEncode({
            ...corpoBase(),
            'id_endereco': valor,
            'endereco': endereco(),
          }),
        );

        await _esperaEnvelope(
          resposta,
          400,
          'CAMPO_INVALIDO',
          campo: 'id_endereco',
        );
        expect(servico.chamado, isFalse);
      });
    }
  });

  group('status no DTO', () {
    Future<Map<String, dynamic>> alunoDe(Response resposta) async =>
        jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;

    test('aluno ativo sai com status true', () async {
      servico.existentes[1] = _alunoExistente(1);

      final corpo = await alunoDe(await _get(controller, '/aluno/1'));

      expect(corpo['status'], isTrue);
    });

    test('aluno inativo sai com status false', () async {
      servico.existentes[1] = _alunoExistente(1).copyWith(status: false);

      final corpo = await alunoDe(await _get(controller, '/aluno/1'));

      expect(corpo['status'], isFalse);
    });

    test('a listagem distingue ativos de inativos', () async {
      servico.existentes
        ..[1] = _alunoExistente(1)
        ..[2] = _alunoExistente(2).copyWith(status: false);

      final pagina = await alunoDe(await _get(controller, '/aluno'));

      final itens = (pagina['itens'] as List).cast<Map<String, dynamic>>();
      expect(itens.map((a) => a['status']), [true, false]);
    });
  });

  group('GET /aluno/<id>', () {
    test('200 com o aluno e o CPF, sem campo clinico nem hash', () async {
      servico.existentes[3] = _alunoExistente(3);

      final resposta = await _get(controller, '/aluno/3');

      expect(resposta.statusCode, 200);
      final corpo =
          jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
      expect(corpo['id_aluno'], 3);
      expect(corpo['cpf'], cpfValido);
      expect(corpo['data_cadastro'], '2025-03-12');
      expect(corpo.containsKey('restricao_medica'), isFalse);
      expect(corpo.containsKey('senha_hash'), isFalse);
    });

    test('404 no envelope com REGISTRO_NAO_ENCONTRADO', () async {
      final resposta = await _get(controller, '/aluno/99');

      expect(resposta.statusCode, 404);
      final corpo =
          jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
      expect(corpo['codigo'], 'REGISTRO_NAO_ENCONTRADO');
      expect(corpo.containsKey('mensagem'), isTrue);
    });

    test('400 quando o id nao e inteiro', () async {
      final resposta = await _get(controller, '/aluno/abc');

      await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'id');
    });
  });

  group('GET /aluno — pagina', () {
    Future<Map<String, dynamic>> corpoDe(Response resposta) async =>
        jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;

    test('sem parametros usa limit=20 e offset=0', () async {
      final resposta = await _get(controller, '/aluno');

      expect(resposta.statusCode, 200);
      expect(servico.paginaPedida, (limit: 20, offset: 0));
      expect(await corpoDe(resposta), {
        'itens': isEmpty,
        'limit': 20,
        'offset': 0,
        'total': 0,
      });
    });

    test('total conta a colecao inteira, nao a pagina', () async {
      for (var id = 1; id <= 5; id++) {
        servico.existentes[id] = _alunoExistente(id);
      }

      final resposta = await _get(controller, '/aluno?limit=2&offset=2');

      expect(resposta.statusCode, 200);
      final corpo = await corpoDe(resposta);
      final itens = (corpo['itens'] as List).cast<Map<String, dynamic>>();
      expect(itens.map((a) => a['id_aluno']), [3, 4]);
      expect(corpo['limit'], 2);
      expect(corpo['offset'], 2);
      expect(corpo['total'], 5);
    });

    test('itens sem campo clinico, hash nem CPF', () async {
      servico.existentes[1] = _alunoExistente(1);

      final corpo = await corpoDe(await _get(controller, '/aluno'));

      final aluno = (corpo['itens'] as List).single as Map<String, dynamic>;
      expect(aluno.containsKey('restricao_medica'), isFalse);
      expect(aluno.containsKey('senha_hash'), isFalse);
      expect(aluno.containsKey('cpf'), isFalse);
    });

    test(
      'item traz o professor do vinculo ativo, ou nulo sem vinculo',
      () async {
        servico.existentes[1] = _alunoExistente(1);
        servico.existentes[2] = _alunoExistente(2);
        servico.professoresAtivos = {1: 'Professora Ana'};

        final corpo = await corpoDe(await _get(controller, '/aluno'));

        final itens = (corpo['itens'] as List).cast<Map<String, dynamic>>();
        expect(itens[0]['professor_nome'], 'Professora Ana');
        expect(itens[1].containsKey('professor_nome'), isTrue);
        expect(itens[1]['professor_nome'], isNull);
      },
    );

    test('limit=100 e o teto, e passa', () async {
      final resposta = await _get(controller, '/aluno?limit=100');

      expect(resposta.statusCode, 200);
      expect(servico.paginaPedida?.limit, 100);
    });

    for (final consulta in const [
      'limit=101',
      'limit=0',
      'limit=-1',
      'limit=abc',
      'limit=',
      'limit=2.5',
      'offset=-1',
      'offset=abc',
      'offset=',
    ]) {
      test('400 para ?$consulta, sem chegar ao service', () async {
        final resposta = await _get(controller, '/aluno?$consulta');

        await _esperaEnvelope(
          resposta,
          400,
          'CAMPO_INVALIDO',
          campo: consulta.split('=').first,
        );
        expect(servico.paginaPedida, isNull);
      });
    }
  });

  group('GET /aluno — filtro status', () {
    Future<Map<String, dynamic>> corpoDe(Response resposta) async =>
        jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;

    List<Object?> idsDe(Map<String, dynamic> corpo) => (corpo['itens'] as List)
        .map((a) => (a as Map<String, dynamic>)['id_aluno'])
        .toList();

    setUp(() {
      servico.existentes[1] = _alunoExistente(1);
      servico.existentes[2] = _alunoExistente(2).copyWith(status: false);
      servico.existentes[3] = _alunoExistente(3);
      servico.existentes[4] = _alunoExistente(4).copyWith(status: false);
      servico.existentes[5] = _alunoExistente(5);
    });

    test('status=ativo lista so ativos e total conta so ativos', () async {
      final resposta = await _get(controller, '/aluno?status=ativo');

      expect(resposta.statusCode, 200);
      expect(servico.filtroAtivoPedido, isTrue);
      final corpo = await corpoDe(resposta);
      expect(idsDe(corpo), [1, 3, 5]);
      expect(corpo['total'], 3);
    });

    test(
      'status=inativo lista so inativos e total conta so inativos',
      () async {
        final resposta = await _get(controller, '/aluno?status=inativo');

        expect(resposta.statusCode, 200);
        expect(servico.filtroAtivoPedido, isFalse);
        final corpo = await corpoDe(resposta);
        expect(idsDe(corpo), [2, 4]);
        expect(corpo['total'], 2);
      },
    );

    test('sem status nao filtra: todos e total de todos', () async {
      final resposta = await _get(controller, '/aluno');

      expect(resposta.statusCode, 200);
      expect(servico.filtroAtivoPedido, isNull);
      final corpo = await corpoDe(resposta);
      expect(idsDe(corpo), [1, 2, 3, 4, 5]);
      expect(corpo['total'], 5);
    });

    test('paginar com filtro devolve so itens do filtro', () async {
      final primeira = await corpoDe(
        await _get(controller, '/aluno?status=ativo&limit=2&offset=0'),
      );
      final segunda = await corpoDe(
        await _get(controller, '/aluno?status=ativo&limit=2&offset=2'),
      );

      expect(idsDe(primeira), [1, 3]);
      expect(idsDe(segunda), [5]);
      expect(segunda['total'], 3);
      expect(segunda['offset'], 2);
    });

    for (final valor in const ['todos', 'Ativo', 'true', '', 'ativos']) {
      test('400 para status=$valor, sem chegar ao service', () async {
        final resposta = await _get(controller, '/aluno?status=$valor');

        await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'status');
        expect(servico.paginaPedida, isNull);
      });
    }
  });

  group('erro inesperado', () {
    test('500 no envelope com ERRO_INTERNO, sem vazar a excecao', () async {
      servico.falhar = true;

      // O `_erroInterno` registra so um rotulo com `print`. A zona captura o
      // que seria impresso: a saida do teste fica limpa e da para conferir
      // que o log aconteceu.
      final log = <String>[];
      final resposta = await runZoned(
        () => _get(controller, '/aluno'),
        zoneSpecification: ZoneSpecification(
          print: (_, _, _, linha) => log.add(linha),
        ),
      );

      // Le uma vez so: o corpo de um Response nao pode ser lido duas vezes.
      final texto = await resposta.readAsString();
      expect(resposta.statusCode, 500);
      expect(
        (jsonDecode(texto) as Map<String, dynamic>)['codigo'],
        'ERRO_INTERNO',
      );
      expect(texto, isNot(contains('falha simulada')), reason: 'cliente');
      expect(log.join('\n'), contains('Erro em /aluno'), reason: 'log');
      expect(
        log.join('\n'),
        isNot(contains('falha simulada')),
        reason: 'log sem mensagem bruta',
      );
    });
  });

  group('PATCH /aluno/<id>', () {
    Future<Response> patch(String caminho, Object corpo) =>
        _comErrorHandler(controller.router.call)(
          Request(
            'PATCH',
            Uri.parse('http://localhost$caminho'),
            body: corpo is String ? corpo : jsonEncode(corpo),
            headers: {'Content-Type': 'application/json'},
            context: {
              chaveIdentidadeContexto: const Identidade(
                id: 1,
                papel: Papel.admin,
              ),
            },
          ),
        );

    // O controller repassa o texto como veio; o `trim` e do service.
    test('200 com o aluno atualizado, so com o que veio', () async {
      servico.existentes[1] = _alunoExistente(1);

      final resposta = await patch('/aluno/1', {'nome': 'Novo Nome'});

      expect(resposta.statusCode, 200);
      final corpo =
          jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
      expect(corpo['nome'], 'Novo Nome');
      expect(corpo.containsKey('cpf'), isFalse);
      expect(servico.atualizacaoRecebida, {
        'nome': 'Novo Nome',
        'telefone': null,
        'email': null,
      });
    });

    for (final chave in const ['senha', 'status', 'id_endereco']) {
      test('recusa "$chave" — nao e editavel por esta rota', () async {
        servico.existentes[1] = _alunoExistente(1);

        final resposta = await patch('/aluno/1', {chave: 'x'});

        await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: chave);
        expect(servico.atualizacaoRecebida, isNull);
      });
    }

    test('corpo vazio -> CAMPO_OBRIGATORIO', () async {
      final resposta = await patch('/aluno/1', <String, Object>{});

      await _esperaEnvelope(resposta, 400, 'CAMPO_OBRIGATORIO');
      expect(servico.atualizacaoRecebida, isNull);
    });

    for (final valor in const [null, '', '   ', 123]) {
      test('recusa nome = ${jsonEncode(valor)}', () async {
        final resposta = await patch('/aluno/1', {'nome': valor});

        await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'nome');
        expect(servico.atualizacaoRecebida, isNull);
      });
    }

    test('recusa telefone com mais de 20 caracteres', () async {
      final resposta = await patch('/aluno/1', {'telefone': '1' * 21});

      await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'telefone');
    });

    test('JSON que nao e objeto -> JSON_INVALIDO', () async {
      final resposta = await patch('/aluno/1', '[1, 2]');

      await _esperaEnvelope(resposta, 400, 'JSON_INVALIDO');
    });

    test('aluno inexistente -> 404', () async {
      final resposta = await patch('/aluno/99', {'nome': 'X'});

      await _esperaEnvelope(resposta, 404, 'REGISTRO_NAO_ENCONTRADO');
    });
  });

  group('PATCH /aluno/<id>/status', () {
    Future<Response> patchStatus(String id, Object corpo) =>
        _comErrorHandler(controller.router.call)(
          Request(
            'PATCH',
            Uri.parse('http://localhost/aluno/$id/status'),
            body: jsonEncode(corpo),
            headers: {'Content-Type': 'application/json'},
            context: {
              chaveIdentidadeContexto: const Identidade(
                id: 1,
                papel: Papel.admin,
              ),
            },
          ),
        );

    for (final status in const [false, true]) {
      test('204 com status=$status', () async {
        servico.existentes[1] = _alunoExistente(1);

        final resposta = await patchStatus('1', {'status': status});

        expect(resposta.statusCode, 204);
        expect(servico.statusRecebido, status);
      });
    }

    test('sem status -> CAMPO_OBRIGATORIO', () async {
      final resposta = await patchStatus('1', <String, Object>{});

      await _esperaEnvelope(
        resposta,
        400,
        'CAMPO_OBRIGATORIO',
        campo: 'status',
      );
    });

    for (final valor in const ['false', 0, 'inativo']) {
      test('recusa status = ${jsonEncode(valor)} — so booleano', () async {
        final resposta = await patchStatus('1', {'status': valor});

        await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'status');
        expect(servico.statusRecebido, isNull);
      });
    }

    test('aluno inexistente -> 404', () async {
      final resposta = await patchStatus('99', {'status': false});

      await _esperaEnvelope(resposta, 404, 'REGISTRO_NAO_ENCONTRADO');
    });
  });

  group('DELETE /aluno/<id>', () {
    Future<Response> delete(String id) =>
        _comErrorHandler(controller.router.call)(
          Request(
            'DELETE',
            Uri.parse('http://localhost/aluno/$id'),
            context: {
              chaveIdentidadeContexto: const Identidade(
                id: 1,
                papel: Papel.admin,
              ),
            },
          ),
        );

    test('204 e o aluno sai', () async {
      servico.existentes[1] = _alunoExistente(1);

      final resposta = await delete('1');

      expect(resposta.statusCode, 204);
      expect(servico.excluidos, [1]);
    });

    test('aluno inexistente -> 404', () async {
      final resposta = await delete('99');

      await _esperaEnvelope(resposta, 404, 'REGISTRO_NAO_ENCONTRADO');
    });

    test('id nao inteiro -> 400', () async {
      final resposta = await delete('abc');

      await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'id');
    });
  });

  group('erros de regra do service chegam no envelope', () {
    final casos = <(String, AlunoException, int, String, String)>[
      (
        'CPF ja cadastrado',
        const AlunoConflictException(CodigoErro.cpfEmUso, campo: 'cpf'),
        409,
        'CPF_EM_USO',
        'cpf',
      ),
      (
        'e-mail ja cadastrado',
        const AlunoConflictException(CodigoErro.emailEmUso, campo: 'email'),
        409,
        'EMAIL_EM_USO',
        'email',
      ),
      (
        'CPF invalido',
        const AlunoValidationException(CodigoErro.cpfInvalido, campo: 'cpf'),
        400,
        'CPF_INVALIDO',
        'cpf',
      ),
      (
        'nascimento nao anterior a hoje',
        const AlunoValidationException(
          CodigoErro.dataNascimentoInvalida,
          campo: 'data_nascimento',
        ),
        400,
        'DATA_NASCIMENTO_INVALIDA',
        'data_nascimento',
      ),
    ];

    for (final (nome, erro, status, codigo, campo) in casos) {
      test('POST: $nome -> $status $codigo', () async {
        servico.erroDoServico = erro;

        final resposta = await _post(controller, _corpo());

        await _esperaEnvelope(resposta, status, codigo, campo: campo);
      });
    }

    test('PATCH: e-mail ja cadastrado -> 409 EMAIL_EM_USO', () async {
      servico.existentes[1] = _alunoExistente(1);
      servico.erroDoServico = const AlunoConflictException(
        CodigoErro.emailEmUso,
        campo: 'email',
      );

      final resposta = await _comErrorHandler(controller.router.call)(
        Request(
          'PATCH',
          Uri.parse('http://localhost/aluno/1'),
          body: jsonEncode({'email': 'outro@exemplo.com'}),
          context: {
            chaveIdentidadeContexto: const Identidade(
              id: 1,
              papel: Papel.admin,
            ),
          },
        ),
      );

      await _esperaEnvelope(resposta, 409, 'EMAIL_EM_USO', campo: 'email');
    });
  });

  group('tamanhos maximos', () {
    Map<String, dynamic> corpoValido() =>
        jsonDecode(_corpo()) as Map<String, dynamic>;

    test('POST: nome com 151 caracteres -> 400', () async {
      final resposta = await _post(
        controller,
        jsonEncode(corpoValido()..['nome'] = 'a' * 151),
      );

      await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'nome');
      expect(servico.chamado, isFalse);
    });

    // A coluna e VARCHAR(255): sem esta checagem o Drift recusava o valor e
    // a resposta era 500.
    final emailLongo = '${'a' * 250}@exemplo.com';

    test('POST: e-mail com mais de 255 caracteres -> 400', () async {
      final resposta = await _post(
        controller,
        jsonEncode(corpoValido()..['email'] = emailLongo),
      );

      await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'email');
      expect(servico.chamado, isFalse);
    });

    test('PATCH: e-mail com mais de 255 caracteres -> 400', () async {
      final resposta = await _comErrorHandler(controller.router.call)(
        Request(
          'PATCH',
          Uri.parse('http://localhost/aluno/1'),
          body: jsonEncode({'email': emailLongo}),
          context: {
            chaveIdentidadeContexto: const Identidade(
              id: 1,
              papel: Papel.admin,
            ),
          },
        ),
      );

      await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'email');
      expect(servico.atualizacaoRecebida, isNull);
    });
  });
  group('telefone com 10 a 11 digitos', () {
    for (final telefone in const ['abc', '119999988', '119999988887']) {
      test('POST recusa "$telefone" -> CAMPO_INVALIDO telefone', () async {
        final resposta = await _post(
          controller,
          _corpoCom({'telefone': telefone}),
        );

        await _esperaEnvelope(
          resposta,
          400,
          'CAMPO_INVALIDO',
          campo: 'telefone',
        );
        expect(servico.chamado, isFalse);
      });

      test('PATCH recusa "$telefone" -> CAMPO_INVALIDO telefone', () async {
        servico.existentes[1] = _alunoExistente(1);
        final resposta = await _patchAluno(controller, '/aluno/1', {
          'telefone': telefone,
        });

        await _esperaEnvelope(
          resposta,
          400,
          'CAMPO_INVALIDO',
          campo: 'telefone',
        );
        expect(servico.atualizacaoRecebida, isNull);
      });
    }

    for (final telefone in const [
      '(11) 99999-8888',
      '11999998888',
      '1133334444',
    ]) {
      test('POST aceita "$telefone"', () async {
        final resposta = await _post(
          controller,
          _corpoCom({'telefone': telefone}),
        );

        expect(resposta.statusCode, 201);
      });
    }
  });

  group('data de nascimento a partir de 1900', () {
    for (final antes in const ['0001-01-01', '1899-12-31']) {
      test('$antes -> 400 CAMPO_INVALIDO, sem chegar ao service', () async {
        final resposta = await _post(controller, _corpo(dataNascimento: antes));

        await _esperaEnvelope(
          resposta,
          400,
          'CAMPO_INVALIDO',
          campo: 'data_nascimento',
        );
        expect(servico.chamado, isFalse);
      });
    }

    test('1900-01-01 passa', () async {
      final resposta = await _post(
        controller,
        _corpo(dataNascimento: '1900-01-01'),
      );

      expect(resposta.statusCode, 201);
      expect(servico.dataRecebida, DateTime(1900, 1, 1));
    });
  });

  group('papel checado antes do corpo', () {
    for (final (nome, papel) in const [
      ('aluno', Papel.aluno),
      ('professor', Papel.professor),
    ]) {
      test(
        'POST de $nome com corpo invalido -> 403, sem validar o corpo',
        () async {
          final resposta = await _postComo(
            controller,
            '{}',
            Identidade(id: 7, papel: papel),
          );

          await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
          expect(servico.chamado, isFalse);
        },
      );

      test('POST de $nome com JSON invalido -> 403', () async {
        final resposta = await _postComo(
          controller,
          'nao e json',
          Identidade(id: 7, papel: papel),
        );

        await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
      });

      test('PATCH status de $nome com corpo invalido -> 403', () async {
        servico.existentes[1] = _alunoExistente(1);
        final resposta = await _patchAluno(controller, '/aluno/1/status', {
          'status': 'sim',
        }, identidade: Identidade(id: 7, papel: papel));

        await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
        expect(servico.statusRecebido, isNull);
      });
    }

    test('PATCH de aluno que nao e o dono com corpo invalido -> 403', () async {
      servico.existentes[1] = _alunoExistente(1);

      final resposta = await _patchAluno(controller, '/aluno/1', {
        'cpf': 'x',
      }, identidade: const Identidade(id: 7, papel: Papel.aluno));

      await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
      expect(servico.atualizacaoRecebida, isNull);
    });

    test('PATCH do proprio aluno com campo da academia -> 403', () async {
      servico.existentes[1] = _alunoExistente(1);

      final resposta = await _patchAluno(controller, '/aluno/1', {
        'cpf': 'x',
      }, identidade: const Identidade(id: 1, papel: Papel.aluno));

      await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
      expect(servico.atualizacaoRecebida, isNull);
    });

    test('PATCH de admin com corpo invalido -> 400', () async {
      servico.existentes[1] = _alunoExistente(1);

      final resposta = await _patchAluno(controller, '/aluno/1', {
        'senha': 'x',
      });

      await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'senha');
    });

    test('PATCH do proprio aluno com telefone valido -> 200', () async {
      servico.existentes[1] = _alunoExistente(1);

      final resposta = await _patchAluno(controller, '/aluno/1', {
        'telefone': '11911112222',
      }, identidade: const Identidade(id: 1, papel: Papel.aluno));

      expect(resposta.statusCode, 200);
      expect(servico.atualizacaoRecebida, {
        'nome': null,
        'telefone': '11911112222',
        'email': null,
      });
    });

    test('admin com corpo vazio segue 400 CAMPO_OBRIGATORIO cpf', () async {
      final resposta = await _post(controller, '{}');

      await _esperaEnvelope(resposta, 400, 'CAMPO_OBRIGATORIO', campo: 'cpf');
    });
  });

  group('PATCH de aluno: dono ou admin antes do corpo', () {
    const invalidos = <(Map<String, Object>, String, String?)>[
      ({}, 'CAMPO_OBRIGATORIO', null),
      ({'x': 1}, 'CAMPO_INVALIDO', 'x'),
      ({'telefone': 'abc'}, 'CAMPO_INVALIDO', 'telefone'),
    ];

    for (final (nome, identidade) in const [
      ('aluno de outro id', Identidade(id: 7, papel: Papel.aluno)),
      ('professor', Identidade(id: 7, papel: Papel.professor)),
    ]) {
      for (final (corpo, _, _) in invalidos) {
        test(
          '$nome com ${jsonEncode(corpo)} -> 403, sem validar o corpo',
          () async {
            servico.existentes[1] = _alunoExistente(1);
            final resposta = await _patchAluno(
              controller,
              '/aluno/1',
              corpo,
              identidade: identidade,
            );

            await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
            expect(servico.atualizacaoRecebida, isNull);
          },
        );
      }

      test('$nome com JSON invalido -> 403', () async {
        servico.existentes[1] = _alunoExistente(1);
        final resposta = await _comErrorHandler(controller.router.call)(
          Request(
            'PATCH',
            Uri.parse('http://localhost/aluno/1'),
            body: 'nao e json',
            headers: {'Content-Type': 'application/json'},
            context: {chaveIdentidadeContexto: identidade},
          ),
        );

        await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
      });
    }

    for (final (corpo, codigo, campo) in invalidos) {
      test('dono com ${jsonEncode(corpo)} -> 400 $codigo', () async {
        servico.existentes[1] = _alunoExistente(1);
        final resposta = await _patchAluno(
          controller,
          '/aluno/1',
          corpo,
          identidade: const Identidade(id: 1, papel: Papel.aluno),
        );

        await _esperaEnvelope(resposta, 400, codigo, campo: campo);
        expect(servico.atualizacaoRecebida, isNull);
      });

      test('admin com ${jsonEncode(corpo)} -> 400 $codigo', () async {
        servico.existentes[1] = _alunoExistente(1);
        final resposta = await _patchAluno(controller, '/aluno/1', corpo);

        await _esperaEnvelope(resposta, 400, codigo, campo: campo);
        expect(servico.atualizacaoRecebida, isNull);
      });
    }

    test('dono com JSON invalido -> 400 JSON_INVALIDO', () async {
      servico.existentes[1] = _alunoExistente(1);
      final resposta = await _comErrorHandler(controller.router.call)(
        Request(
          'PATCH',
          Uri.parse('http://localhost/aluno/1'),
          body: 'nao e json',
          headers: {'Content-Type': 'application/json'},
          context: {
            chaveIdentidadeContexto: const Identidade(
              id: 1,
              papel: Papel.aluno,
            ),
          },
        ),
      );

      await _esperaEnvelope(resposta, 400, 'JSON_INVALIDO');
    });
  });

  group('PATCH do proprio aluno: telefone e endereco', () {
    const dono = Identidade(id: 1, papel: Papel.aluno);
    const enderecoValido = {
      'rua': 'Rua das Flores',
      'numero': '10',
      'bairro': 'Centro',
      'cidade': 'Cascavel',
      'uf': 'PR',
      'cep': '85800000',
    };

    Future<Response> patchDono(Object corpo) =>
        _patchAluno(controller, '/aluno/1', corpo, identidade: dono);

    setUp(() {
      servico.existentes[1] = _alunoExistente(1);
    });

    test('endereco valido chega ao service e responde 200', () async {
      final resposta = await patchDono({'endereco': enderecoValido});

      expect(resposta.statusCode, 200);
      final endereco = servico.enderecoAtualizado!;
      expect(endereco.rua, 'Rua das Flores');
      expect(endereco.cep, '85800000');
      expect(servico.atualizacaoRecebida, {
        'nome': null,
        'telefone': null,
        'email': null,
      });
    });

    test('telefone e endereco juntos chegam ao service', () async {
      final resposta = await patchDono({
        'telefone': '11911112222',
        'endereco': enderecoValido,
      });

      expect(resposta.statusCode, 200);
      expect(servico.atualizacaoRecebida!['telefone'], '11911112222');
      expect(servico.enderecoAtualizado!.cidade, 'Cascavel');
    });

    for (final chave in const [
      'nome',
      'email',
      'cpf',
      'data_nascimento',
      'senha',
    ]) {
      test('"$chave" junto de telefone -> 403, nada gravado', () async {
        final resposta = await patchDono({
          'telefone': '11911112222',
          chave: 'x',
        });

        await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
        expect(servico.atualizacaoRecebida, isNull);
        expect(servico.enderecoAtualizado, isNull);
      });
    }

    test('campo da academia vence endereco invalido -> 403', () async {
      final resposta = await patchDono({
        'nome': 'Outro',
        'endereco': {'uf': 'XX'},
      });

      await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
      expect(servico.atualizacaoRecebida, isNull);
    });

    test(
      'endereco com CEP mascarado -> 400 endereco.cep, sem service',
      () async {
        final resposta = await patchDono({
          'endereco': {...enderecoValido, 'cep': '85800-000'},
        });

        await _esperaEnvelope(
          resposta,
          400,
          'CAMPO_INVALIDO',
          campo: 'endereco.cep',
        );
        expect(servico.atualizacaoRecebida, isNull);
      },
    );

    test('endereco sem rua -> 400 CAMPO_OBRIGATORIO endereco.rua', () async {
      final resposta = await patchDono({
        'endereco': Map.of(enderecoValido)..remove('rua'),
      });

      await _esperaEnvelope(
        resposta,
        400,
        'CAMPO_OBRIGATORIO',
        campo: 'endereco.rua',
      );
      expect(servico.atualizacaoRecebida, isNull);
    });

    test('endereco que nao e objeto -> 400 CAMPO_INVALIDO endereco', () async {
      final resposta = await patchDono({'endereco': 'Rua das Flores'});

      await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'endereco');
      expect(servico.atualizacaoRecebida, isNull);
    });

    test('endereco null remove o endereco e responde 200', () async {
      final resposta = await patchDono({'endereco': null});

      expect(resposta.statusCode, 200);
      expect(servico.removerEnderecoRecebido, isTrue);
      expect(servico.enderecoAtualizado, isNull);
    });

    test('endereco null com telefone: remove e troca o telefone', () async {
      final resposta = await patchDono({
        'telefone': '11911112222',
        'endereco': null,
      });

      expect(resposta.statusCode, 200);
      expect(servico.atualizacaoRecebida!['telefone'], '11911112222');
      expect(servico.removerEnderecoRecebido, isTrue);
    });

    test('endereco ausente nao pede remocao', () async {
      await patchDono({'telefone': '11911112222'});

      expect(servico.removerEnderecoRecebido, isFalse);
    });

    test('endereco null com campo de academia -> 403, nada gravado', () async {
      final resposta = await patchDono({'nome': 'Outro', 'endereco': null});

      await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
      expect(servico.atualizacaoRecebida, isNull);
      expect(servico.removerEnderecoRecebido, isNull);
    });

    test('id_endereco solto -> 400 CAMPO_INVALIDO id_endereco', () async {
      final resposta = await patchDono({'id_endereco': 3});

      await _esperaEnvelope(
        resposta,
        400,
        'CAMPO_INVALIDO',
        campo: 'id_endereco',
      );
      expect(servico.atualizacaoRecebida, isNull);
    });

    for (final telefone in const [
      '   ',
      '119999988',
      '111111111111111111111',
    ]) {
      test('telefone "$telefone" -> 400 CAMPO_INVALIDO telefone', () async {
        final resposta = await patchDono({'telefone': telefone});

        await _esperaEnvelope(
          resposta,
          400,
          'CAMPO_INVALIDO',
          campo: 'telefone',
        );
        expect(servico.atualizacaoRecebida, isNull);
      });
    }

    test('admin grava endereco por esta rota -> 200', () async {
      final resposta = await _patchAluno(controller, '/aluno/1', {
        'endereco': enderecoValido,
      });

      expect(resposta.statusCode, 200);
      expect(servico.enderecoAtualizado?.cep, '85800000');
    });
  });

  group('PATCH do proprio aluno: saude', () {
    const dono = Identidade(id: 1, papel: Papel.aluno);

    Future<Response> patchDono(Object corpo) =>
        _patchAluno(controller, '/aluno/1', corpo, identidade: dono);

    String? saudeRecebida(String chave) => chave == 'restricao_medica'
        ? servico.restricaoRecebida
        : servico.observacaoRecebida;

    setUp(() {
      servico.existentes[1] = _alunoExistente(1);
    });

    test('dono grava restricao_medica e observacao_saude', () async {
      final resposta = await patchDono({
        'restricao_medica': 'Lesao no joelho',
        'observacao_saude': 'Evitar impacto',
      });

      expect(resposta.statusCode, 200);
      expect(servico.restricaoRecebida, 'Lesao no joelho');
      expect(servico.observacaoRecebida, 'Evitar impacto');
      expect(servico.atualizacaoRecebida, {
        'nome': null,
        'telefone': null,
        'email': null,
      });
    });

    test('null e texto so de espacos limpam o campo', () async {
      final resposta = await patchDono({
        'restricao_medica': null,
        'observacao_saude': '   ',
      });

      expect(resposta.statusCode, 200);
      expect(servico.restricaoRecebida, '');
      expect(servico.observacaoRecebida, '');
    });

    test('texto e aparado antes de ir ao service', () async {
      await patchDono({'observacao_saude': '  Usar bombinha  '});

      expect(servico.observacaoRecebida, 'Usar bombinha');
    });

    test('campo ausente nao vai ao service', () async {
      await patchDono({'telefone': '11911112222'});

      expect(servico.restricaoRecebida, isNull);
      expect(servico.observacaoRecebida, isNull);
    });

    for (final chave in const ['restricao_medica', 'observacao_saude']) {
      test('$chave com 500 caracteres -> 200', () async {
        final resposta = await patchDono({chave: 'a' * 500});

        expect(resposta.statusCode, 200);
        expect(saudeRecebida(chave), 'a' * 500);
      });

      test('$chave com 500 caracteres cercados de espacos -> 200', () async {
        final resposta = await patchDono({chave: '  ${'a' * 500}  '});

        expect(resposta.statusCode, 200);
        expect(saudeRecebida(chave), 'a' * 500);
      });

      test('$chave com 501 caracteres -> 400, nada gravado', () async {
        final resposta = await patchDono({chave: 'a' * 501});

        await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: chave);
        expect(servico.atualizacaoRecebida, isNull);
        expect(saudeRecebida(chave), isNull);
      });

      test('$chave conta caracteres, nao bytes', () async {
        final aceito = await patchDono({chave: '\u{1F600}' * 500});
        expect(aceito.statusCode, 200);

        final recusado = await patchDono({chave: '\u{1F600}' * 501});
        await _esperaEnvelope(recusado, 400, 'CAMPO_INVALIDO', campo: chave);
      });

      test('$chave que nao e texto -> 400 CAMPO_INVALIDO', () async {
        for (final valor in [
          3,
          true,
          ['x'],
        ]) {
          final resposta = await patchDono({chave: valor});

          await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: chave);
        }
        expect(servico.atualizacaoRecebida, isNull);
      });
    }

    test('campo travado junto de saude -> 403, nada gravado', () async {
      final resposta = await patchDono({
        'restricao_medica': 'Asma',
        'nome': 'Outro',
      });

      await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
      expect(servico.atualizacaoRecebida, isNull);
      expect(servico.restricaoRecebida, isNull);
    });

    test('aluno de outro id com saude -> 403, nada gravado', () async {
      final resposta = await _patchAluno(controller, '/aluno/1', {
        'observacao_saude': 'Asma',
      }, identidade: const Identidade(id: 7, papel: Papel.aluno));

      await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
      expect(servico.observacaoRecebida, isNull);
    });

    for (final chave in const ['restricao_medica', 'observacao_saude']) {
      test('admin envia $chave -> 403 ACESSO_NEGADO, nada gravado', () async {
        final resposta = await _patchAluno(controller, '/aluno/1', {
          chave: 'Asma',
        });

        await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
        expect(servico.atualizacaoRecebida, isNull);
        expect(servico.restricaoRecebida, isNull);
        expect(servico.observacaoRecebida, isNull);
      });
    }
  });

  group('GET /aluno/<id> do proprio aluno', () {
    test('dono recebe CPF, nascimento e saude, sem hash', () async {
      servico.existentes[1] = _alunoExistente(1);

      final resposta = await _get(
        controller,
        '/aluno/1',
        identidade: const Identidade(id: 1, papel: Papel.aluno),
      );

      expect(resposta.statusCode, 200);
      final corpo =
          jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
      expect(corpo['cpf'], cpfValido);
      expect(corpo['data_nascimento'], '1995-03-20');
      expect(corpo['data_cadastro'], '2025-03-12');
      expect(corpo['restricao_medica'], 'Hipertensao');
      expect(corpo.containsKey('observacao_saude'), isTrue);
      expect(corpo['observacao_saude'], isNull);
      expect(corpo.containsKey('senha_hash'), isFalse);
    });

    test('dono com endereco recebe o objeto endereco', () async {
      servico.existentes[1] = _alunoExistente(1, idEndereco: 3);
      servico.enderecoDoPerfil = _enderecoFalso();

      final resposta = await _get(
        controller,
        '/aluno/1',
        identidade: const Identidade(id: 1, papel: Papel.aluno),
      );

      expect(resposta.statusCode, 200);
      final corpo =
          jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
      expect(corpo['endereco'], {
        'rua': 'Rua das Flores',
        'numero': '10',
        'bairro': 'Centro',
        'cidade': 'Cascavel',
        'uf': 'PR',
        'cep': '85800000',
        'pais': 'Brasil',
      });
    });

    test('dono sem id_endereco recebe endereco null', () async {
      servico.existentes[1] = _alunoExistente(1);

      final resposta = await _get(
        controller,
        '/aluno/1',
        identidade: const Identidade(id: 1, papel: Papel.aluno),
      );

      expect(resposta.statusCode, 200);
      final corpo =
          jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
      expect(corpo.containsKey('endereco'), isTrue);
      expect(corpo['endereco'], isNull);
    });

    test('dono nao usa a leitura do admin', () async {
      servico.existentes[1] = _alunoExistente(1);

      await _get(
        controller,
        '/aluno/1',
        identidade: const Identidade(id: 1, papel: Papel.aluno),
      );

      expect(servico.cadastrosLidos, 0);
    });
  });

  group('GET /aluno/<id> do admin', () {
    Future<Map<String, dynamic>> corpoDe(Response resposta) async =>
        jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;

    test('recebe CPF, nascimento e endereco, sem saude nem hash', () async {
      servico.existentes[1] = _alunoExistente(1, idEndereco: 3);
      servico.enderecoDoPerfil = _enderecoFalso();

      final resposta = await _get(controller, '/aluno/1');

      expect(resposta.statusCode, 200);
      final corpo = await corpoDe(resposta);
      expect(corpo['cpf'], cpfValido);
      expect(corpo['data_nascimento'], '1995-03-20');
      expect(corpo['endereco'], {
        'rua': 'Rua das Flores',
        'numero': '10',
        'bairro': 'Centro',
        'cidade': 'Cascavel',
        'uf': 'PR',
        'cep': '85800000',
        'pais': 'Brasil',
      });
      expect(corpo.containsKey('restricao_medica'), isFalse);
      expect(corpo.containsKey('observacao_saude'), isFalse);
      expect(corpo.containsKey('senha_hash'), isFalse);
      expect(servico.cadastrosLidos, 1);
    });

    test('aluno sem endereco: endereco null', () async {
      servico.existentes[1] = _alunoExistente(1);

      final corpo = await corpoDe(await _get(controller, '/aluno/1'));

      expect(corpo.containsKey('endereco'), isTrue);
      expect(corpo['endereco'], isNull);
    });

    test('a listagem continua sem CPF, nascimento nem endereco', () async {
      servico.existentes[1] = _alunoExistente(1, idEndereco: 3);

      final corpo = await corpoDe(await _get(controller, '/aluno'));

      final aluno = (corpo['itens'] as List).single as Map<String, dynamic>;
      expect(aluno.containsKey('cpf'), isFalse);
      expect(aluno.containsKey('data_nascimento'), isFalse);
      expect(aluno.containsKey('endereco'), isFalse);
    });
  });

  group('PATCH /aluno/<id> do admin: CPF, nascimento e endereco', () {
    const enderecoValido = {
      'rua': 'Rua das Flores',
      'numero': '10',
      'bairro': 'Centro',
      'cidade': 'Cascavel',
      'uf': 'PR',
      'cep': '85800000',
    };

    setUp(() {
      servico.existentes[1] = _alunoExistente(1);
    });

    test('CPF chega ao service e responde 200', () async {
      final resposta = await _patchAluno(controller, '/aluno/1', {
        'cpf': '111.444.777-35',
      });

      expect(resposta.statusCode, 200);
      expect(servico.cpfRecebido, '111.444.777-35');
    });

    test('todos os campos do admin juntos chegam ao service', () async {
      final resposta = await _patchAluno(controller, '/aluno/1', {
        'nome': 'Novo Nome',
        'email': 'novo@exemplo.com',
        'telefone': '11911112222',
        'cpf': '11144477735',
        'data_nascimento': '1990-01-15',
        'endereco': enderecoValido,
      });

      expect(resposta.statusCode, 200);
      expect(servico.atualizacaoRecebida, {
        'nome': 'Novo Nome',
        'telefone': '11911112222',
        'email': 'novo@exemplo.com',
      });
      expect(servico.cpfRecebido, '11144477735');
      expect(servico.nascimentoRecebido, DateTime(1990, 1, 15));
      expect(servico.enderecoAtualizado?.rua, 'Rua das Flores');
    });

    test('campo ausente chega nulo ao service', () async {
      await _patchAluno(controller, '/aluno/1', {'nome': 'So Nome'});

      expect(servico.cpfRecebido, isNull);
      expect(servico.nascimentoRecebido, isNull);
      expect(servico.enderecoAtualizado, isNull);
    });

    for (final bruta in const ['20/03/1995', '1995-02-30', '1899-12-31', '']) {
      test(
        'data_nascimento "$bruta" -> 400 CAMPO_INVALIDO, sem service',
        () async {
          final resposta = await _patchAluno(controller, '/aluno/1', {
            'data_nascimento': bruta,
          });

          await _esperaEnvelope(
            resposta,
            400,
            'CAMPO_INVALIDO',
            campo: 'data_nascimento',
          );
          expect(servico.atualizacaoRecebida, isNull);
        },
      );
    }

    for (final valor in const [null, '', '   ', 123]) {
      test('cpf = ${jsonEncode(valor)} -> 400 CAMPO_INVALIDO cpf', () async {
        final resposta = await _patchAluno(controller, '/aluno/1', {
          'cpf': valor,
        });

        await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'cpf');
        expect(servico.atualizacaoRecebida, isNull);
      });
    }

    test('endereco null remove o endereco e responde 200', () async {
      final resposta = await _patchAluno(controller, '/aluno/1', {
        'endereco': null,
      });

      expect(resposta.statusCode, 200);
      expect(servico.removerEnderecoRecebido, isTrue);
      expect(servico.enderecoAtualizado, isNull);
    });

    test('endereco null com nome e cpf: campos e remocao chegam juntos', () async {
      final resposta = await _patchAluno(controller, '/aluno/1', {
        'nome': 'Novo Nome',
        'cpf': '11144477735',
        'endereco': null,
      });

      expect(resposta.statusCode, 200);
      expect(servico.atualizacaoRecebida!['nome'], 'Novo Nome');
      expect(servico.cpfRecebido, '11144477735');
      expect(servico.removerEnderecoRecebido, isTrue);
    });

    test(
      'endereco invalido -> 400 endereco.cep, nada vai ao service',
      () async {
        final resposta = await _patchAluno(controller, '/aluno/1', {
          'cpf': '11144477735',
          'endereco': {...enderecoValido, 'cep': '85800-000'},
        });

        await _esperaEnvelope(
          resposta,
          400,
          'CAMPO_INVALIDO',
          campo: 'endereco.cep',
        );
        expect(servico.atualizacaoRecebida, isNull);
        expect(servico.cpfRecebido, isNull);
      },
    );

    final regras =
        <(String, Map<String, Object>, AlunoException, int, String, String)>[
          (
            'CPF invalido',
            {'cpf': '11111111111'},
            const AlunoValidationException(
              CodigoErro.cpfInvalido,
              campo: 'cpf',
            ),
            400,
            'CPF_INVALIDO',
            'cpf',
          ),
          (
            'CPF de outro aluno',
            {'cpf': '11144477735'},
            const AlunoConflictException(CodigoErro.cpfEmUso, campo: 'cpf'),
            409,
            'CPF_EM_USO',
            'cpf',
          ),
          (
            'e-mail de outra conta',
            {'email': 'outro@exemplo.com'},
            const AlunoConflictException(CodigoErro.emailEmUso, campo: 'email'),
            409,
            'EMAIL_EM_USO',
            'email',
          ),
          (
            'nascimento hoje ou futuro',
            {'data_nascimento': '2999-01-01'},
            const AlunoValidationException(
              CodigoErro.dataNascimentoInvalida,
              campo: 'data_nascimento',
            ),
            400,
            'DATA_NASCIMENTO_INVALIDA',
            'data_nascimento',
          ),
        ];

    for (final (nome, corpo, erro, status, codigo, campo) in regras) {
      test('$nome -> $status $codigo', () async {
        servico.erroDoServico = erro;

        final resposta = await _patchAluno(controller, '/aluno/1', corpo);

        await _esperaEnvelope(resposta, status, codigo, campo: campo);
      });
    }

    for (final chave in const ['restricao_medica', 'observacao_saude']) {
      test('admin com $chave junto de CPF -> 403, nada gravado', () async {
        final resposta = await _patchAluno(controller, '/aluno/1', {
          'cpf': '11144477735',
          chave: 'Asma',
        });

        await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
        expect(servico.atualizacaoRecebida, isNull);
        expect(servico.cpfRecebido, isNull);
      });
    }

    for (final corpo in const [
      {'cpf': '11144477735'},
      {'data_nascimento': '1990-01-15'},
      {'telefone': '11911112222', 'cpf': '11144477735'},
    ]) {
      test(
        'proprio aluno com ${jsonEncode(corpo)} -> 403, nada gravado',
        () async {
          final resposta = await _patchAluno(
            controller,
            '/aluno/1',
            corpo,
            identidade: const Identidade(id: 1, papel: Papel.aluno),
          );

          await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
          expect(servico.atualizacaoRecebida, isNull);
        },
      );
    }
  });

  group('PATCH /aluno/<id>/senha', () {
    const senhaValida = 'Novasenha1#';

    Future<Response> patchSenha(
      String id,
      Object corpo, {
      Identidade identidade = const Identidade(id: 1, papel: Papel.admin),
    }) => _comErrorHandler(controller.router.call)(
      Request(
        'PATCH',
        Uri.parse('http://localhost/aluno/$id/senha'),
        body: corpo is String ? corpo : jsonEncode(corpo),
        headers: {'Content-Type': 'application/json'},
        context: {chaveIdentidadeContexto: identidade},
      ),
    );

    setUp(() {
      servico.existentes[1] = _alunoExistente(1);
    });

    test('admin redefine: 204 sem corpo e a senha chega ao service', () async {
      final log = <String>[];
      final resposta = await runZoned(
        () => patchSenha('1', {'senha': senhaValida}),
        zoneSpecification: ZoneSpecification(
          print: (_, _, _, linha) => log.add(linha),
        ),
      );

      expect(resposta.statusCode, 204);
      expect(await resposta.readAsString(), isEmpty);
      expect(servico.senhaRecebida, senhaValida);
      expect(log.join('\n'), isNot(contains(senhaValida)));
    });

    for (final (nome, identidade) in const [
      ('proprio aluno', Identidade(id: 1, papel: Papel.aluno)),
      ('outro aluno', Identidade(id: 7, papel: Papel.aluno)),
      ('professor', Identidade(id: 7, papel: Papel.professor)),
    ]) {
      test('$nome -> 403, sem chegar ao service', () async {
        final resposta = await patchSenha('1', {
          'senha': senhaValida,
        }, identidade: identidade);

        await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
        expect(servico.senhaRecebida, isNull);
      });

      test('$nome com corpo invalido -> 403, sem validar o corpo', () async {
        final resposta = await patchSenha(
          '1',
          'nao e json',
          identidade: identidade,
        );

        await _esperaEnvelope(resposta, 403, 'ACESSO_NEGADO');
      });
    }

    for (final (rotulo, senha) in const [
      ('7 caracteres', 'Abcde1#'),
      ('13 caracteres', 'Abcdefghij1#x'),
      ('sem maiuscula', 'senhaboa1#'),
      ('sem especial', 'Senhaboa1'),
    ]) {
      test('senha com $rotulo -> 400 CAMPO_INVALIDO senha', () async {
        final resposta = await patchSenha('1', {'senha': senha});

        final texto = await resposta.readAsString();
        expect(resposta.statusCode, 400);
        final corpo = jsonDecode(texto) as Map<String, dynamic>;
        expect(corpo['codigo'], 'CAMPO_INVALIDO');
        expect(corpo['campo'], 'senha');
        expect(texto, isNot(contains(senha)), reason: 'senha sem eco');
        expect(servico.senhaRecebida, isNull);
      });
    }

    for (final (rotulo, senha) in const [
      ('8 caracteres', 'Abcdef1#'),
      ('12 caracteres', 'Abcdefghi1#x'),
    ]) {
      test('senha com $rotulo passa', () async {
        final resposta = await patchSenha('1', {'senha': senha});

        expect(resposta.statusCode, 204);
        expect(servico.senhaRecebida, senha);
      });
    }

    for (final corpo in const [
      <String, Object?>{},
      {'senha': null},
      {'senha': ''},
      {'senha': 12345678},
    ]) {
      test('${jsonEncode(corpo)} -> 400 CAMPO_OBRIGATORIO senha', () async {
        final resposta = await patchSenha('1', corpo);

        await _esperaEnvelope(
          resposta,
          400,
          'CAMPO_OBRIGATORIO',
          campo: 'senha',
        );
        expect(servico.senhaRecebida, isNull);
      });
    }

    test('chave alem de senha -> 400 CAMPO_INVALIDO', () async {
      final resposta = await patchSenha('1', {
        'senha': senhaValida,
        'confirmacao': senhaValida,
      });

      await _esperaEnvelope(
        resposta,
        400,
        'CAMPO_INVALIDO',
        campo: 'confirmacao',
      );
      expect(servico.senhaRecebida, isNull);
    });

    test('JSON invalido -> 400 JSON_INVALIDO', () async {
      final resposta = await patchSenha('1', 'nao e json');

      await _esperaEnvelope(resposta, 400, 'JSON_INVALIDO');
    });

    test('aluno inexistente -> 404', () async {
      final resposta = await patchSenha('99', {'senha': senhaValida});

      await _esperaEnvelope(resposta, 404, 'REGISTRO_NAO_ENCONTRADO');
    });

    test('id nao inteiro -> 400 CAMPO_INVALIDO id', () async {
      final resposta = await patchSenha('abc', {'senha': senhaValida});

      await _esperaEnvelope(resposta, 400, 'CAMPO_INVALIDO', campo: 'id');
    });

    test('erro inesperado -> 500 sem a senha na resposta nem no log', () async {
      servico.erroDoServico = StateError('falha com $senhaValida');

      final log = <String>[];
      final resposta = await runZoned(
        () => patchSenha('1', {'senha': senhaValida}),
        zoneSpecification: ZoneSpecification(
          print: (_, _, _, linha) => log.add(linha),
        ),
      );

      final texto = await resposta.readAsString();
      expect(resposta.statusCode, 500);
      expect(texto, isNot(contains(senhaValida)));
      expect(log.join('\n'), isNot(contains(senhaValida)));
    });
  });
}
