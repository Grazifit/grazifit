import 'package:drift/drift.dart' show DriftWrappedException;
import 'package:postgres/postgres.dart' as pg;
import 'package:shared/dtos/pagina_serializer.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../../shared/autorizacao/identidade.dart';
import '../../shared/erros/tradutor_erro_banco.dart';
import '../../shared/http/respostas.dart';
import '../../shared/middleware/identidade_middleware.dart';
import 'vinculo_exception.dart';
import 'vinculo_service.dart';

/// Forma da requisicao e status HTTP. Permissao e regra ficam no service.
class VinculoController {
  VinculoController(this._service);
  final VinculoService _service;

  static const int _limitPadrao = 20;

  Router get router => Router()
    ..get('/vinculos', _listar)
    ..post('/vinculos', _criar)
    ..get('/vinculos/disponiveis', _disponiveis)
    ..get('/vinculos/inativos', _inativos)
    ..post('/vinculos/<id>/encerrar', _encerrar)
    ..get('/vinculos/alunos/<idAluno>', _alunoVinculado);

  Future<Response> _listar(Request req) => _executar(req, (identidade) async {
    final params = req.url.queryParameters;
    final pagina = _pagina(params);
    if (pagina.erro != null) return pagina.erro!;
    final status = params['status'];
    if (status != null && status != 'ativo' && status != 'encerrado') {
      return campoInvalido('status', 'Deve ser ativo ou encerrado.');
    }
    final resultado = await _service.listar(
      identidade,
      ativo: status == null ? null : status == 'ativo',
      busca: params['busca'],
      limit: pagina.limit,
      offset: pagina.offset,
    );
    return _paginaJson(
      resultado.itens.map((i) => i.toJson()).toList(),
      pagina.limit,
      pagina.offset,
      resultado.total,
    );
  });

  Future<Response> _criar(Request req) => _executar(req, (identidade) async {
    // Aluno recebe 403 antes de qualquer validacao do corpo.
    if (identidade.papel == Papel.aluno) throw const AcessoNegado();
    final corpo = await lerObjetoJson(req);
    if (corpo == null) {
      return envelopeErro(
        CodigoErro.jsonInvalido,
        mensagem: 'Corpo deve ser um objeto JSON.',
      );
    }
    final desconhecida = chaveDesconhecida(corpo, ['id_aluno', 'id_professor']);
    if (desconhecida != null) return desconhecida;
    if (identidade.papel == Papel.professor &&
        corpo.containsKey('id_professor')) {
      return campoInvalido(
        'id_professor',
        'Professor cria vinculo apenas para si.',
      );
    }
    if (!corpo.containsKey('id_aluno') || corpo['id_aluno'] == null) {
      return envelopeErro(
        CodigoErro.campoObrigatorio,
        campo: 'id_aluno',
        mensagem: 'Informe id_aluno.',
      );
    }
    if (corpo['id_aluno'] is! int) {
      return campoInvalido('id_aluno', 'Deve ser um inteiro positivo.');
    }
    final idProfessor = corpo['id_professor'];
    if (idProfessor != null && idProfessor is! int) {
      return campoInvalido('id_professor', 'Deve ser um inteiro positivo.');
    }
    final vinculo = await _service.criar(
      identidade,
      idAluno: corpo['id_aluno'] as int,
      idProfessor: idProfessor as int?,
    );
    return jsonResposta(201, vinculo.toJson());
  });

  Future<Response> _disponiveis(Request req) =>
      _executar(req, (identidade) async {
        final params = req.url.queryParameters;
        final pagina = _pagina(params);
        if (pagina.erro != null) return pagina.erro!;
        final resultado = await _service.disponiveis(
          identidade,
          busca: params['busca'],
          limit: pagina.limit,
          offset: pagina.offset,
        );
        return _paginaJson(
          resultado.itens.map((i) => i.toJson()).toList(),
          pagina.limit,
          pagina.offset,
          resultado.total,
        );
      });

  Future<Response> _inativos(Request req) => _executar(req, (identidade) async {
    final pagina = _pagina(req.url.queryParameters);
    if (pagina.erro != null) return pagina.erro!;
    final resultado = await _service.inativos(
      identidade,
      limit: pagina.limit,
      offset: pagina.offset,
    );
    return _paginaJson(
      resultado.itens.map((i) => i.toJson()).toList(),
      pagina.limit,
      pagina.offset,
      resultado.total,
    );
  });

  Future<Response> _encerrar(Request req, String id) =>
      _executar(req, (identidade) async {
        exigirAdmin(identidade);
        final idVinculo = int.tryParse(id);
        if (idVinculo == null || idVinculo <= 0) {
          return campoInvalido('id', 'Deve ser um inteiro positivo.');
        }
        final vinculo = await _service.encerrar(identidade, idVinculo);
        return jsonResposta(200, vinculo.toJson());
      });

  Future<Response> _alunoVinculado(Request req, String idAluno) =>
      _executar(req, (identidade) async {
        final id = int.tryParse(idAluno);
        if (id == null || id <= 0) {
          return campoInvalido('id', 'Deve ser um inteiro positivo.');
        }
        final aluno = await _service.alunoVinculado(identidade, id);
        return jsonResposta(200, aluno.toJson());
      });

  Future<Response> _executar(
    Request req,
    Future<Response> Function(Identidade identidade) acao,
  ) async {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) {
      return envelopeErro(
        CodigoErro.tokenInvalido,
        mensagem: 'Autenticacao necessaria.',
      );
    }
    try {
      return await acao(identidade);
    } on AcessoNegado {
      return envelopeErro(CodigoErro.acessoNegado, mensagem: 'Acesso negado.');
    } on VinculoException catch (e) {
      return envelopeErro(e.codigo, campo: e.campo, mensagem: _mensagem(e));
    } catch (e) {
      final causa = e is DriftWrappedException ? e.cause : e;
      if (causa is pg.ServerException) {
        final codigo = traduzirErroBanco(causa);
        if (codigo != null) {
          return envelopeErro(
            codigo,
            campo: codigo == CodigoErro.vinculoJaAtivo ? 'id_aluno' : null,
            mensagem: _mensagemCodigo(codigo),
          );
        }
      }
      // ignore: avoid_print
      print(resumoDaFalhaVinculoParaLog(e));
      return envelopeErro(
        CodigoErro.erroInterno,
        mensagem: 'Erro interno no servidor.',
      );
    }
  }

  ({int limit, int offset, Response? erro}) _pagina(
    Map<String, String> params,
  ) {
    final limit = params.containsKey('limit')
        ? int.tryParse(params['limit']!)
        : _limitPadrao;
    if (limit == null || limit < 1 || limit > VinculoService.limitMaximo) {
      return (
        limit: 0,
        offset: 0,
        erro: campoInvalido(
          'limit',
          'Deve ser um inteiro de 1 a ${VinculoService.limitMaximo}.',
        ),
      );
    }
    final offset = params.containsKey('offset')
        ? int.tryParse(params['offset']!)
        : 0;
    if (offset == null || offset < 0) {
      return (
        limit: 0,
        offset: 0,
        erro: campoInvalido('offset', 'Deve ser um inteiro >= 0.'),
      );
    }
    return (limit: limit, offset: offset, erro: null);
  }

  Response _paginaJson(
    List<Map<String, dynamic>> itens,
    int limit,
    int offset,
    int total,
  ) => jsonResposta(
    200,
    paginaToJson(itens: itens, limit: limit, offset: offset, total: total),
  );

  String _mensagem(VinculoException e) => switch (e.codigo) {
    CodigoErro.campoInvalido => 'Campo invalido: ${e.campo}.',
    CodigoErro.campoObrigatorio => 'Informe ${e.campo}.',
    _ => _mensagemCodigo(e.codigo),
  };

  String _mensagemCodigo(CodigoErro codigo) => switch (codigo) {
    CodigoErro.vinculoJaAtivo => 'Aluno ja possui vinculo ativo.',
    CodigoErro.registroNaoEncontrado => 'Registro nao encontrado.',
    CodigoErro.professorNaoEncontrado => 'Professor nao encontrado.',
    CodigoErro.registroEmUso => 'Vinculo ja encerrado.',
    _ => 'Requisicao rejeitada.',
  };
}

/// Tipo do erro e, se houver, sqlstate e constraint: sem mensagem nem valores.
String resumoDaFalhaVinculoParaLog(Object erro) {
  final causa = erro is DriftWrappedException ? erro.cause : erro;
  final partes = <String>['Erro em /vinculos', 'tipo=${causa.runtimeType}'];
  if (causa is pg.ServerException) {
    if (causa.code != null) partes.add('sqlstate=${causa.code}');
    if (causa.constraintName != null) {
      partes.add('constraint=${causa.constraintName}');
    }
  }
  return partes.join(' ');
}
