import 'package:postgres/postgres.dart' as pg;
import 'package:shared/dtos/pagina_serializer.dart';
import 'package:shared/dtos/treino_serializer.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../../shared/autorizacao/identidade.dart';
import '../../shared/erros/treino_exception.dart';
import '../../shared/erros/tradutor_erro_banco.dart';
import '../../shared/http/respostas.dart';
import '../../shared/middleware/identidade_middleware.dart';
import 'treino_repository.dart';
import 'treino_service.dart';

/// Forma da requisicao e montagem do JSON. Sem regra de negocio nem decisao
/// de permissao (`docs/guia-desenvolvimento.md` §4.3).
class TreinoController {
  TreinoController(this._service);

  final TreinoService _service;

  // Tamanhos aceitos — espelham as colunas de `treino` e `treino_exercicio`.
  static const int _nomeMax = 120;
  static const int _cargaMax = 30;
  static const int _int4Max = 2147483647;

  static const int _limitPadrao = 20;
  static const int _limitMaximo = 100;

  static const List<String> _camposCriacao = [
    'nome',
    'tipo',
    'id_aluno',
    'id_professor',
    'exercicios',
  ];
  static const List<String> _camposEdicao = [
    'nome',
    'tipo',
    'id_aluno',
    'id_professor',
    'exercicios',
  ];
  static const List<String> _camposExercicio = [
    'id_exercicio',
    'series',
    'repeticoes',
    'carga',
    'duracao_minutos',
    'duracao_segundos',
  ];

  /// Campos inteiros da prescricao. Quais sao obrigatorios depende do tipo do
  /// exercicio: isso e conferido no service.
  static const List<String> _inteirosExercicio = [
    'series',
    'repeticoes',
    'duracao_minutos',
    'duracao_segundos',
  ];

  /// `/treinos/livres` vem antes de `/treinos/<id>`: o roteador casa na ordem
  /// de registro, e "livres" nao e um id.
  Router get router => Router()
    ..get('/treinos/livres', _listarLivres)
    ..get('/treinos/livres/<id>', _buscarLivrePorId)
    ..get('/treinos/historico', _historico)
    ..post('/treinos/<id>/execucoes', _registrarExecucao)
    ..get('/treinos/alunos-vinculados', _listarAlunosVinculados)
    ..post('/treinos', _criar)
    ..get('/treinos', _listar)
    ..get('/treinos/<id>', _buscarPorId)
    ..patch('/treinos/<id>', _atualizar)
    ..delete('/treinos/<id>', _excluir);

  Future<Response> _listarAlunosVinculados(Request req) async {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) return _semToken();
    return _executar(() async {
      final alunos = await _service.listarAlunosVinculados(identidade);
      return jsonResposta(200, {
        'itens': [
          for (final aluno in alunos)
            {
              'id_aluno': aluno.id,
              'nome': aluno.nome,
              'ultima_avaliacao': aluno.ultimaAvaliacao,
            },
        ],
      });
    });
  }

  Future<Response> _listarLivres(Request req) async {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) return _semToken();

    final p = req.url.queryParameters;
    final limit = p['limit'] == null ? 100 : int.tryParse(p['limit']!);
    if (limit == null || limit < 1 || limit > _limitMaximo) {
      return campoInvalido(
        'limit',
        'Deve ser um inteiro de 1 a $_limitMaximo.',
      );
    }
    final offset = p['offset'] == null ? 0 : int.tryParse(p['offset']!);
    if (offset == null || offset < 0) {
      return campoInvalido('offset', 'Deve ser um inteiro maior ou igual a 0.');
    }

    final pagina = await _service.listarLivres(
      identidade,
      limit: limit,
      offset: offset,
    );
    return jsonResposta(
      200,
      paginaToJson(
        itens: [
          for (final t in pagina.itens)
            {'id_treino': t.idTreino, 'nome': t.nome, 'tipo': t.tipo},
        ],
        limit: limit,
        offset: offset,
        total: pagina.total,
      ),
    );
  }

  /// `POST /treinos/{id}/execucoes`: o aluno confirma que executou o treino.
  /// Nao tem corpo: o aluno vem do token e a data e a de hoje.
  Future<Response> _registrarExecucao(Request req, String id) {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) return Future.value(_semToken());
    return _comId(id, (idTreino) async {
      final execucao = await _service.registrarExecucao(
        idTreino,
        identidade: identidade,
      );
      return jsonResposta(
        201,
        execucaoTreinoToPublicJson(
          idHistorico: execucao.idHistorico,
          idTreino: execucao.idTreino,
          treinoNome: execucao.treinoNome,
          dataExecucao: execucao.dataExecucao,
          status: execucao.status,
        ),
      );
    });
  }

  /// `GET /treinos/historico`: execucoes do aluno logado nos ultimos 30 dias.
  Future<Response> _historico(Request req) async {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) return _semToken();

    final p = req.url.queryParameters;
    final limit = p['limit'] == null ? _limitPadrao : int.tryParse(p['limit']!);
    if (limit == null || limit < 1 || limit > _limitMaximo) {
      return campoInvalido(
        'limit',
        'Deve ser um inteiro de 1 a $_limitMaximo.',
      );
    }
    final offset = p['offset'] == null ? 0 : int.tryParse(p['offset']!);
    if (offset == null || offset < 0) {
      return campoInvalido('offset', 'Deve ser um inteiro maior ou igual a 0.');
    }

    return _executar(() async {
      final pagina = await _service.historico(
        identidade,
        limit: limit,
        offset: offset,
      );
      return jsonResposta(
        200,
        paginaToJson(
          itens: [
            for (final e in pagina.itens)
              execucaoTreinoToPublicJson(
                idHistorico: e.idHistorico,
                idTreino: e.idTreino,
                treinoNome: e.treinoNome,
                dataExecucao: e.dataExecucao,
                status: e.status,
              ),
          ],
          limit: limit,
          offset: offset,
          total: pagina.total,
        ),
      );
    });
  }

  Future<Response> _criar(Request req) async {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) return _semToken();
    final payload = await lerObjetoJson(req);
    if (payload == null) return _envelope(CodigoErro.jsonInvalido);

    final desconhecida = chaveDesconhecida(payload, _camposCriacao);
    if (desconhecida != null) return desconhecida;

    for (final obrigatorio in ['nome', 'tipo', 'exercicios']) {
      if (payload[obrigatorio] == null) {
        return _envelope(CodigoErro.campoObrigatorio, campo: obrigatorio);
      }
    }

    final formaInvalida = _validarNomeTipo(payload) ?? _validarIds(payload);
    if (formaInvalida != null) return formaInvalida;

    final exercicios = _lerExercicios(payload['exercicios']);
    if (exercicios.erro != null) return exercicios.erro!;

    return _executar(() async {
      final treino = await _service.criar(
        identidade: identidade,
        nome: payload['nome'] as String,
        tipo: payload['tipo'] as String,
        idAluno: payload['id_aluno'] as int?,
        idProfessor: payload['id_professor'] as int?,
        exercicios: exercicios.itens!,
      );
      return jsonResposta(201, _treinoJson(treino));
    });
  }

  Future<Response> _listar(Request req) async {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) return _semToken();
    final p = req.url.queryParameters;

    final limit = p['limit'] == null ? _limitPadrao : int.tryParse(p['limit']!);
    if (limit == null || limit < 1 || limit > _limitMaximo) {
      return campoInvalido(
        'limit',
        'Deve ser um inteiro de 1 a $_limitMaximo.',
      );
    }
    final offset = p['offset'] == null ? 0 : int.tryParse(p['offset']!);
    if (offset == null || offset < 0) {
      return campoInvalido('offset', 'Deve ser um inteiro maior ou igual a 0.');
    }
    final idAluno = p['id_aluno'] == null ? null : int.tryParse(p['id_aluno']!);
    if (p['id_aluno'] != null && (idAluno == null || idAluno < 1)) {
      return campoInvalido('id_aluno', 'Deve ser um numero inteiro positivo.');
    }
    final origem = p['origem'];
    if (origem != null && origem != 'livre' && origem != 'personalizado') {
      return campoInvalido('origem', 'Deve ser livre ou personalizado.');
    }

    return _executar(() async {
      final pagina = await _service.listar(
        identidade: identidade,
        idAluno: idAluno,
        origem: origem,
        limit: limit,
        offset: offset,
      );
      return jsonResposta(
        200,
        paginaToJson(
          itens: pagina.itens.map(_treinoJson).toList(),
          limit: limit,
          offset: offset,
          total: pagina.total,
        ),
      );
    });
  }

  /// Detalhe de um treino livre. Personalizado nao e achado por aqui (404).
  Future<Response> _buscarLivrePorId(Request req, String id) {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) return Future.value(_semToken());
    return _comId(id, (idTreino) async {
      final treino = await _service.buscarLivrePorId(
        idTreino,
        identidade: identidade,
      );
      return jsonResposta(200, _treinoJson(treino));
    });
  }

  Future<Response> _buscarPorId(Request req, String id) {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) return Future.value(_semToken());
    return _comId(id, (idTreino) async {
      final treino = await _service.buscarPorId(
        idTreino,
        identidade: identidade,
      );
      return jsonResposta(200, _treinoJson(treino));
    });
  }

  /// Edita so o que vier no corpo. Origem (`id_aluno`, `id_professor`) nao
  /// muda. `exercicios` substitui a lista inteira.
  Future<Response> _atualizar(Request req, String id) {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) return Future.value(_semToken());
    return _comId(id, (idTreino) async {
      final payload = await lerObjetoJson(req);
      if (payload == null) return _envelope(CodigoErro.jsonInvalido);

      final desconhecida = chaveDesconhecida(payload, _camposEdicao);
      if (desconhecida != null) return desconhecida;
      if (payload.isEmpty) {
        return _envelope(
          CodigoErro.campoObrigatorio,
          mensagem: 'Informe ao menos um campo: ${_camposEdicao.join(', ')}.',
        );
      }
      for (final chave in payload.keys) {
        if (payload[chave] == null) {
          return campoInvalido(chave, 'Nao pode ser nulo.');
        }
      }

      final formaInvalida = _validarNomeTipo(payload) ?? _validarIds(payload);
      if (formaInvalida != null) return formaInvalida;

      List<EntradaExercicio>? itens;
      if (payload.containsKey('exercicios')) {
        final exercicios = _lerExercicios(payload['exercicios']);
        if (exercicios.erro != null) return exercicios.erro!;
        itens = exercicios.itens;
      }

      final treino = await _service.atualizar(
        idTreino,
        identidade: identidade,
        nome: payload['nome'] as String?,
        tipo: payload['tipo'] as String?,
        idAluno: payload['id_aluno'] as int?,
        idProfessor: payload['id_professor'] as int?,
        exercicios: itens,
      );
      return jsonResposta(200, _treinoJson(treino));
    });
  }

  /// Exclusao real. Treino com execucao registrada: 409 `REGISTRO_EM_USO`.
  Future<Response> _excluir(Request req, String id) {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) return Future.value(_semToken());
    return _comId(id, (idTreino) async {
      await _service.excluir(idTreino, identidade: identidade);
      return Response(204);
    });
  }

  // --- Validacao de forma ---

  /// Confere `nome` e `tipo` quando presentes: texto preenchido, tamanho e
  /// opcao valida.
  Response? _validarNomeTipo(Map<String, dynamic> payload) {
    if (payload.containsKey('nome')) {
      final nome = payload['nome'];
      if (nome is! String ||
          nome.trim().isEmpty ||
          nome.trim().length > _nomeMax) {
        return campoInvalido('nome', 'Deve ter de 1 a $_nomeMax caracteres.');
      }
    }
    if (payload.containsKey('tipo') &&
        !TreinoService.tipos.contains(payload['tipo'])) {
      return campoInvalido(
        'tipo',
        'Deve ser um de: ${TreinoService.tipos.join(', ')}.',
      );
    }
    return null;
  }

  /// `id_aluno` e `id_professor`, quando presentes e nao nulos, sao inteiros
  /// positivos. Nulo vale como ausente.
  Response? _validarIds(Map<String, dynamic> payload) {
    for (final campo in ['id_aluno', 'id_professor']) {
      final valor = payload[campo];
      if (valor == null) continue;
      if (valor is! int || valor < 1 || valor > _int4Max) {
        return campoInvalido(campo, 'Deve ser um numero inteiro positivo.');
      }
    }
    return null;
  }

  /// `exercicios`: lista de objetos `{id_exercicio, ...prescricao}`. So
  /// `id_exercicio` e sempre obrigatorio; a prescricao tem a forma do tipo do
  /// exercicio (service). O primeiro item culpado vira `exercicios[i].campo`.
  ({List<EntradaExercicio>? itens, Response? erro}) _lerExercicios(
    Object? bruto,
  ) {
    if (bruto is! List) {
      return (
        itens: null,
        erro: campoInvalido('exercicios', 'Deve ser uma lista.'),
      );
    }
    final itens = <EntradaExercicio>[];
    for (var i = 0; i < bruto.length; i++) {
      final item = bruto[i];
      if (item is! Map<String, dynamic>) {
        return (
          itens: null,
          erro: campoInvalido('exercicios[$i]', 'Deve ser um objeto.'),
        );
      }
      final desconhecida = item.keys
          .where((k) => !_camposExercicio.contains(k))
          .firstOrNull;
      if (desconhecida != null) {
        return (
          itens: null,
          erro: campoInvalido(
            'exercicios[$i].$desconhecida',
            'Campo nao aceito. Aceitos: ${_camposExercicio.join(', ')}.',
          ),
        );
      }
      if (item['id_exercicio'] == null) {
        return (
          itens: null,
          erro: _envelope(
            CodigoErro.campoObrigatorio,
            campo: 'exercicios[$i].id_exercicio',
          ),
        );
      }
      // Campo ausente e `null` valem o mesmo: nao informado.
      for (final campo in ['id_exercicio', ..._inteirosExercicio]) {
        final valor = item[campo];
        if (valor == null) continue;
        if (valor is! int || valor < 1 || valor > _int4Max) {
          return (
            itens: null,
            erro: campoInvalido(
              'exercicios[$i].$campo',
              'Deve ser um numero inteiro positivo.',
            ),
          );
        }
      }
      final carga = item['carga'];
      if (carga != null &&
          (carga is! String ||
              carga.trim().isEmpty ||
              carga.trim().length > _cargaMax)) {
        return (
          itens: null,
          erro: campoInvalido(
            'exercicios[$i].carga',
            'Deve ter de 1 a $_cargaMax caracteres.',
          ),
        );
      }
      itens.add(
        EntradaExercicio(
          idExercicio: item['id_exercicio'] as int,
          series: item['series'] as int?,
          repeticoes: item['repeticoes'] as int?,
          carga: carga == null ? null : (carga as String).trim(),
          duracaoMinutos: item['duracao_minutos'] as int?,
          duracaoSegundos: item['duracao_segundos'] as int?,
        ),
      );
    }
    return (itens: itens, erro: null);
  }

  // --- Resposta ---

  Future<Response> _comId(
    String id,
    Future<Response> Function(int idTreino) acao,
  ) {
    final idTreino = int.tryParse(id);
    if (idTreino == null) {
      return Future.value(campoInvalido('id', 'Deve ser um numero inteiro.'));
    }
    return _executar(() => acao(idTreino));
  }

  /// Unico ponto que converte excecao em resposta HTTP.
  Future<Response> _executar(Future<Response> Function() acao) async {
    try {
      return await acao();
    } catch (erro, stackTrace) {
      return switch (erro) {
        AcessoNegado() => _envelope(CodigoErro.acessoNegado),
        TreinoException(:final codigo, :final campo) => _envelope(
          codigo,
          campo: campo,
          mensagem:
              campo == 'id_professor' && codigo == CodigoErro.campoInvalido
              ? 'Nao ha vinculo ativo entre o professor e o aluno.'
              : null,
        ),
        pg.ServerException() => _erroDoBanco(erro, stackTrace),
        _ => erroInterno(erro, stackTrace, rotulo: '/treinos'),
      };
    }
  }

  /// Falha do banco pelo tradutor unico; sem mapeamento, 500.
  Response _erroDoBanco(pg.ServerException erro, StackTrace stackTrace) {
    final codigo = traduzirErroBanco(erro);
    if (codigo == null) {
      return erroInterno(erro, stackTrace, rotulo: '/treinos');
    }
    return _envelope(codigo);
  }

  Response _semToken() => _envelope(CodigoErro.tokenInvalido);

  Response _envelope(CodigoErro codigo, {String? campo, String? mensagem}) =>
      envelopeErro(
        codigo,
        campo: campo,
        mensagem: mensagem ?? _mensagemDeApoio(codigo),
      );

  String _mensagemDeApoio(CodigoErro codigo) => switch (codigo) {
    CodigoErro.tokenInvalido => 'Autenticacao necessaria ou token invalido.',
    CodigoErro.acessoNegado => 'Acesso negado.',
    CodigoErro.registroNaoEncontrado => 'Treino nao encontrado.',
    CodigoErro.registroEmUso =>
      'Treino tem execucoes registradas e nao pode ser excluido.',
    CodigoErro.jsonInvalido => 'Corpo da requisicao nao e um JSON valido.',
    CodigoErro.campoObrigatorio => 'Campo obrigatorio ausente.',
    CodigoErro.campoInvalido => 'Campo em formato invalido.',
    CodigoErro.erroInterno => 'Erro interno no servidor.',
    _ => 'Requisicao rejeitada.',
  };

  /// Toda resposta com treino passa por aqui: o DTO e um so.
  Map<String, dynamic> _treinoJson(Treino treino) => treinoToPublicJson(
    idTreino: treino.idTreino,
    idAdmin: treino.idAdmin,
    idAluno: treino.idAluno,
    idProfessor: treino.idProfessor,
    alunoNome: treino.alunoNome,
    professorNome: treino.professorNome,
    nome: treino.nome,
    tipo: treino.tipo,
    exercicios: [
      for (final e in treino.exercicios)
        treinoExercicioToPublicJson(
          idExercicio: e.idExercicio,
          nome: e.nome,
          dificuldade: e.dificuldade,
          tipo: e.tipo,
          ordem: e.ordem,
          series: e.series,
          repeticoes: e.repeticoes,
          carga: e.carga,
          duracaoMinutos: e.duracaoMinutos,
          duracaoSegundos: e.duracaoSegundos,
        ),
    ],
  );
}
