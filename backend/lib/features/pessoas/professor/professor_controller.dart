import 'dart:convert';

import 'package:drift_postgres/drift_postgres.dart' show PgDate;
import 'package:postgres/postgres.dart' as pg;
import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/dtos/pagina_serializer.dart';
import 'package:shared/dtos/professor_serializer.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:shared/validacoes/senha.dart';
import 'package:shared/validacoes/telefone.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../../../database/database.dart' show EnderecoData, ProfessorData;
import '../../../shared/autorizacao/identidade.dart';
import '../../../shared/erros/professor_exception.dart';
import '../../../shared/erros/status_http.dart';
import '../../../shared/erros/tradutor_erro_banco.dart';
import '../../../shared/middleware/identidade_middleware.dart';
import 'professor_service.dart';

/// Forma da requisição e montagem do DTO — nada além disso.
///
/// Sem regra de negócio: o que este arquivo decide é se o corpo tem a forma
/// esperada e qual status HTTP corresponde à exceção que subiu.
class ProfessorController {
  final ProfessorService _service;

  ProfessorController(this._service);

  static const int _limitPadrao = 20;
  static const int _limitMaximo = 100;

  Router get router {
    final router = Router();
    router.post('/professor', _criar);
    router.get('/professor', _listar);
    router.get('/professor/<id>', _buscarPorId);
    router.patch('/professor/<id>', _atualizar);
    router.patch('/professor/<id>/senha', _redefinirSenha);
    router.delete('/professor/<id>', _deletar);
    return router;
  }

  // ---------------------------------------------------------------- handlers

  Future<Response> _criar(Request request) async {
    final identidade = identidadeDaRequisicao(request);
    if (identidade == null) return _envelope(401, CodigoErro.tokenInvalido);
    final negado = _negarSeNaoAdmin(identidade);
    if (negado != null) return negado;
    final payload = await _lerCorpo(request);
    if (payload == null) return _erroDeForma('JSON inválido.');

    if (payload.containsKey('id_endereco')) {
      return _campoInvalido('id_endereco', 'Envie o objeto endereco.');
    }

    final cpf = _texto(payload['cpf']);
    final senha = _texto(payload['senha']);
    final nome = _texto(payload['nome']);
    final telefone = _texto(payload['telefone']);
    final email = _texto(payload['email']);

    for (final obrigatorio in {
      'cpf': cpf,
      'senha': senha,
      'nome': nome,
      'telefone': telefone,
      'email': email,
    }.entries) {
      if (obrigatorio.value == null) {
        return _erroDeForma('Campo "${obrigatorio.key}" é obrigatório.');
      }
    }

    if (nome!.trim().length > 150) {
      return _erroDeForma('Campo "nome" deve ter de 1 a 150 caracteres.');
    }
    if (telefone!.trim().length > 20) {
      return _erroDeForma('Campo "telefone" deve ter até 20 caracteres.');
    }
    if (!RegraTelefone.valido(telefone)) {
      return _erroDeForma(
        'Campo "telefone" deve ter de 10 a 11 dígitos, com DDD.',
      );
    }
    final motivoSenha = RegraSenha.validar(senha!);
    if (motivoSenha != null) return _erroDeForma(motivoSenha.mensagem);

    final endereco = EnderecoDto.doCorpo(payload[EnderecoDto.chave]);

    try {
      final professor = await _service.criar(
        identidade: identidade,
        cpf: cpf!,
        senha: senha,
        nome: nome,
        telefone: telefone,
        email: email!,
        endereco: endereco,
      );
      return _json(201, _paraJson(professor));
    } on ProfessorException catch (e) {
      return _tratarProfessor(e);
    } on AcessoNegado {
      return _envelope(403, CodigoErro.acessoNegado);
    } on pg.ServerException catch (e, st) {
      return _tratarBanco(e, st);
    } catch (e, st) {
      return _erroInterno(e, st);
    }
  }

  /// Listagem paginada, em ordem alfabetica. Mesmo contrato de `GET /aluno`.
  Future<Response> _listar(Request request) async {
    final identidade = identidadeDaRequisicao(request);
    if (identidade == null) return _envelope(401, CodigoErro.tokenInvalido);
    final negado = _negarSeNaoAdmin(identidade);
    if (negado != null) return negado;

    final parametros = request.url.queryParameters;
    final limit = _parametroInteiro(parametros['limit'], padrao: _limitPadrao);
    if (limit == null || limit < 1 || limit > _limitMaximo) {
      return _campoInvalido(
        'limit',
        'Deve ser um inteiro de 1 a $_limitMaximo.',
      );
    }

    final offset = _parametroInteiro(parametros['offset'], padrao: 0);
    if (offset == null || offset < 0) {
      return _campoInvalido('offset', 'Deve ser um inteiro >= 0.');
    }

    final status = parametros['status'];
    if (status != null && status != 'ativo' && status != 'inativo') {
      return _campoInvalido('status', 'Deve ser ativo ou inativo.');
    }
    final ativo = status == null ? null : status == 'ativo';

    try {
      final pagina = await _service.buscarProfessores(
        identidade,
        limit: limit,
        offset: offset,
        ativo: ativo,
      );
      return _json(
        200,
        paginaToJson(
          itens: pagina.itens.map(_paraJson).toList(),
          limit: limit,
          offset: offset,
          total: pagina.total,
        ),
      );
    } on ProfessorException catch (e) {
      return _tratarProfessor(e);
    } on AcessoNegado {
      return _envelope(403, CodigoErro.acessoNegado);
    } on pg.ServerException catch (e, st) {
      return _tratarBanco(e, st);
    } catch (e, st) {
      return _erroInterno(e, st);
    }
  }

  /// Cadastro completo para o administrador ou o próprio professor.
  Future<Response> _buscarPorId(Request request, String id) async {
    final identidade = identidadeDaRequisicao(request);
    if (identidade == null) return _envelope(401, CodigoErro.tokenInvalido);
    final idProfessor = int.tryParse(id);
    if (!podeAcessarCadastroProfessor(identidade, idProfessor)) {
      return _envelope(403, CodigoErro.acessoNegado);
    }
    if (idProfessor == null) return _erroDeForma('Id inválido.');

    try {
      final cadastro = await _service.buscarCadastro(identidade, idProfessor);
      return _json(200, _cadastroJson(cadastro.professor, cadastro.endereco));
    } on ProfessorException catch (e) {
      return _tratarProfessor(e);
    } on AcessoNegado {
      return _envelope(403, CodigoErro.acessoNegado);
    } on pg.ServerException catch (e, st) {
      return _tratarBanco(e, st);
    } catch (e, st) {
      return _erroInterno(e, st);
    }
  }

  Future<Response> _atualizar(Request request, String id) async {
    final identidade = identidadeDaRequisicao(request);
    if (identidade == null) return _envelope(401, CodigoErro.tokenInvalido);
    final idProfessor = int.tryParse(id);
    if (!podeAcessarCadastroProfessor(identidade, idProfessor)) {
      return _envelope(403, CodigoErro.acessoNegado);
    }
    if (idProfessor == null) return _erroDeForma('Id inválido.');

    final payload = await _lerCorpo(request);
    if (payload == null) return _erroDeForma('JSON inválido.');

    const camposDoPerfil = {'nome', 'telefone', EnderecoDto.chave};
    if (identidade.papel == Papel.professor &&
        payload.keys.any((campo) => !camposDoPerfil.contains(campo))) {
      return _envelope(403, CodigoErro.acessoNegado);
    }

    if (payload.containsKey('senha')) {
      return _campoInvalido(
        'senha',
        'Use PATCH /professor/<id>/senha para trocar a senha.',
      );
    }

    final erroDeForma = _validarFormaAtualizacao(payload);
    if (erroDeForma != null) return _erroDeForma(erroDeForma);

    if (payload.containsKey('id_endereco')) {
      return _campoInvalido('id_endereco', 'Envie o objeto endereco.');
    }
    final endereco = _enderecoDaAtualizacao(payload);

    try {
      final professor = await _service.atualizar(
        identidade: identidade,
        idProfessor: idProfessor,
        nome: _texto(payload['nome']),
        email: _texto(payload['email']),
        telefone: _texto(payload['telefone']),
        status: payload['status'] as bool?,
        endereco: endereco,
      );
      return _json(200, _paraJson(professor));
    } on ProfessorException catch (e) {
      return _tratarProfessor(e);
    } on AcessoNegado {
      return _envelope(403, CodigoErro.acessoNegado);
    } on pg.ServerException catch (e, st) {
      return _tratarBanco(e, st);
    } catch (e, st) {
      return _erroInterno(e, st);
    }
  }

  /// Corpo `{ "senha": "..." }`. Responde 204 sem corpo; a senha nao volta
  /// nem vai para o log.
  Future<Response> _redefinirSenha(Request request, String id) async {
    final identidade = identidadeDaRequisicao(request);
    if (identidade == null) return _envelope(401, CodigoErro.tokenInvalido);
    final negado = _negarSeNaoAdmin(identidade);
    if (negado != null) return negado;
    final idProfessor = int.tryParse(id);
    if (idProfessor == null) {
      return _campoInvalido('id', 'Deve ser um numero inteiro.');
    }

    final payload = await _lerCorpo(request);
    if (payload == null) return _envelope(400, CodigoErro.jsonInvalido);

    final naoAceita = payload.keys
        .where((chave) => chave != 'senha')
        .firstOrNull;
    if (naoAceita != null) {
      return _campoInvalido(naoAceita, 'Envie apenas senha.');
    }

    if (!payload.containsKey('senha')) {
      return _envelope(400, CodigoErro.campoObrigatorio, campo: 'senha');
    }
    final senha = _texto(payload['senha']);
    if (senha == null) {
      return _campoInvalido('senha', 'Deve ser um texto não vazio.');
    }
    final motivo = RegraSenha.validar(senha);
    if (motivo != null) return _campoInvalido('senha', motivo.mensagem);

    try {
      await _service.redefinirSenha(identidade, idProfessor, senha: senha);
      return Response(204);
    } on ProfessorException catch (e) {
      return _tratarProfessor(e);
    } on AcessoNegado {
      return _envelope(403, CodigoErro.acessoNegado);
    } on pg.ServerException catch (e, st) {
      return _tratarBanco(e, st);
    } catch (e, st) {
      return _erroInterno(e, st);
    }
  }

  Future<Response> _deletar(Request request, String id) async {
    final identidade = identidadeDaRequisicao(request);
    if (identidade == null) return _envelope(401, CodigoErro.tokenInvalido);
    final negado = _negarSeNaoAdmin(identidade);
    if (negado != null) return negado;
    final idProfessor = int.tryParse(id);
    if (idProfessor == null) return _erroDeForma('Id inválido.');

    try {
      await _service.deletar(identidade, idProfessor);
      return Response(204);
    } on ProfessorException catch (e) {
      return _tratarProfessor(e);
    } on AcessoNegado {
      return _envelope(403, CodigoErro.acessoNegado);
    } on pg.ServerException catch (e, st) {
      return _tratarBanco(e, st);
    } catch (e, st) {
      return _erroInterno(e, st);
    }
  }

  // ------------------------------------------------------------------ forma

  /// Papel checado antes de ler o corpo, para que quem nao e admin receba 403
  /// mesmo com corpo invalido. A regra continua em `exigirAdmin`.
  Response? _negarSeNaoAdmin(Identidade identidade) {
    try {
      exigirAdmin(identidade);
      return null;
    } on AcessoNegado {
      return _envelope(403, CodigoErro.acessoNegado);
    }
  }

  Future<Map<String, dynamic>?> _lerCorpo(Request request) async {
    try {
      final corpo = jsonDecode(await request.readAsString());
      return corpo is Map<String, dynamic> ? corpo : null;
    } catch (_) {
      return null;
    }
  }

  /// No PATCH todo campo é opcional, mas o que vier precisa ter a forma certa.
  String? _validarFormaAtualizacao(Map<String, dynamic> p) {
    if (p.containsKey('nome')) {
      final nome = _texto(p['nome']);
      if (nome == null || nome.trim().length > 150) {
        return 'Campo "nome" deve ter de 1 a 150 caracteres.';
      }
    }
    if (p.containsKey('telefone')) {
      final telefone = _texto(p['telefone']);
      if (telefone == null || telefone.trim().length > 20) {
        return 'Campo "telefone" deve ter de 1 a 20 caracteres.';
      }
      if (!RegraTelefone.valido(telefone)) {
        return 'Campo "telefone" deve ter de 10 a 11 dígitos, com DDD.';
      }
    }
    if (p.containsKey('email') && _texto(p['email']) == null) {
      return 'Campo "email" deve ser um texto não vazio.';
    }
    if (p.containsKey('status') && p['status'] is! bool) {
      return 'Campo "status" deve ser verdadeiro ou falso.';
    }
    return null;
  }

  String? _texto(Object? valor) {
    if (valor is! String) return null;
    return valor.trim().isEmpty ? null : valor;
  }

  /// Ausente vira [padrao]; presente e nao inteiro vira `null` (400).
  int? _parametroInteiro(String? bruto, {required int padrao}) =>
      bruto == null ? padrao : int.tryParse(bruto);

  Map<String, dynamic> _paraJson(ProfessorData p) => professorToPublicJson(
    idProfessor: p.idProfessor,
    nome: p.nome,
    email: p.email,
    telefone: p.telefone,
    status: p.status,
    dataCadastro: _dataIso(p.dataCadastro),
  );

  Map<String, dynamic> _cadastroJson(ProfessorData p, EnderecoData? endereco) =>
      professorCadastroToJson(
        idProfessor: p.idProfessor,
        nome: p.nome,
        email: p.email,
        telefone: p.telefone,
        status: p.status,
        cpf: p.cpf,
        dataCadastro: _dataIso(p.dataCadastro),
        endereco: endereco == null ? null : _enderecoDto(endereco),
      );

  /// `AAAA-MM-DD`, o formato do corpo de criacao.
  static String _dataIso(PgDate data) =>
      '${data.year.toString().padLeft(4, '0')}-'
      '${data.month.toString().padLeft(2, '0')}-'
      '${data.day.toString().padLeft(2, '0')}';

  /// Colunas de `endereco` na forma do `EnderecoDto` do cadastro.
  static EnderecoDto _enderecoDto(EnderecoData endereco) => EnderecoDto(
    rua: endereco.rua,
    numero: endereco.numero,
    complemento: endereco.complemento,
    bairro: endereco.bairro,
    cidade: endereco.cidade,
    uf: endereco.uf,
    cep: endereco.cep,
    pais: endereco.pais,
  );

  // ------------------------------------------------------------------ erros

  Response _tratarProfessor(ProfessorException e) => switch (e) {
    ProfessorValidationException() => _envelope(400, e.codigo, campo: e.campo),
    ProfessorConflictException() => _envelope(409, e.codigo, campo: e.campo),
    ProfessorNotFoundException() => _envelope(404, e.codigo),
  };

  Response _tratarBanco(pg.ServerException e, StackTrace st) {
    final codigo = traduzirErroBanco(e);
    if (codigo == null) return _erroInterno(e, st);

    return _envelope(statusHttp(codigo), codigo, campo: _campoDe(codigo));
  }

  Response _erroInterno(Object erro, StackTrace st) {
    // ignore: avoid_print
    print(resumoDaFalhaProfessorParaLog(erro));
    return _json(500, {'erro': 'Erro interno.'});
  }

  Response _json(int status, Map<String, dynamic> corpo) => Response(
    status,
    body: jsonEncode(corpo),
    headers: {'Content-Type': 'application/json'},
  );

  Response _envelope(
    int status,
    CodigoErro codigo, {
    String? campo,
    String? mensagem,
  }) => _json(status, {
    'codigo': codigo.valor,
    'mensagem': mensagem ?? _mensagemDeApoio(codigo),
    'campo': ?campo,
  });

  Response _erroDeForma(String mensagem) => _json(400, {'erro': mensagem});

  Response _campoInvalido(String campo, String mensagem) => _envelope(
    400,
    CodigoErro.campoInvalido,
    campo: campo,
    mensagem: mensagem,
  );

  /// No PATCH, `endereco: null` e recusado: a rota nao remove endereco.
  EnderecoDto? _enderecoDaAtualizacao(Map<String, dynamic> p) {
    if (p.containsKey(EnderecoDto.chave) && p[EnderecoDto.chave] == null) {
      throw const EnderecoInvalido(
        CodigoErro.campoInvalido,
        EnderecoDto.chave,
        'Deve ser um objeto.',
      );
    }
    return EnderecoDto.doCorpo(p[EnderecoDto.chave]);
  }

  String _mensagemDeApoio(CodigoErro codigo) => switch (codigo) {
    CodigoErro.cpfInvalido => 'CPF em formato inválido.',
    CodigoErro.emailInvalido => 'E-mail em formato inválido.',
    CodigoErro.cpfEmUso => 'CPF já cadastrado.',
    CodigoErro.emailEmUso => 'E-mail já cadastrado.',
    CodigoErro.registroEmUso =>
      'Professor possui vínculos, cronogramas, aulas ou treinos.',
    CodigoErro.professorNaoEncontrado => 'Professor não encontrado.',
    CodigoErro.tokenInvalido => 'Autenticação necessária.',
    CodigoErro.acessoNegado => 'Acesso negado.',
    _ => 'Requisição rejeitada.',
  };

  String? _campoDe(CodigoErro codigo) => switch (codigo) {
    CodigoErro.cpfEmUso || CodigoErro.cpfInvalido => 'cpf',
    CodigoErro.emailEmUso || CodigoErro.emailInvalido => 'email',
    _ => null,
  };
}

/// Tipo do erro e, se houver, sqlstate e constraint: sem mensagem nem parâmetros.
String resumoDaFalhaProfessorParaLog(Object erro) {
  final partes = <String>['Erro em /professor', 'tipo=${erro.runtimeType}'];
  if (erro is pg.ServerException) {
    if (erro.code != null) partes.add('sqlstate=${erro.code}');
    if (erro.constraintName != null) {
      partes.add('constraint=${erro.constraintName}');
    }
  }
  return partes.join(' ');
}
