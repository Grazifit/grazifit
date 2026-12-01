import 'dart:convert';

import 'package:drift/drift.dart' show DriftWrappedException;
import 'package:drift_postgres/drift_postgres.dart' show PgDate;
import 'package:postgres/postgres.dart' as pg;
import 'package:shared/dtos/aluno_serializer.dart';
import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/dtos/pagina_serializer.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:shared/validacoes/senha.dart';
import 'package:shared/validacoes/telefone.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../../../database/database.dart' show AlunoData, EnderecoData;
import '../../../shared/autorizacao/identidade.dart';
import '../../../shared/erros/status_http.dart';
import '../../../shared/erros/tradutor_erro_banco.dart';
import '../../../shared/erros/aluno_exception.dart';
import '../../../shared/middleware/identidade_middleware.dart';
import 'aluno_service.dart';

/// Forma da requisicao e montagem do DTO. Sem regra de negocio nem decisao
/// de permissao.
class AlunoController {
  final AlunoService _service;

  AlunoController(this._service);

  Router get router {
    final router = Router();
    router.post('/aluno', _createAluno);
    router.get('/aluno', _buscarAlunos);
    router.get('/aluno/<id>', _buscarAlunoPorId);
    router.patch('/aluno/<id>', _atualizarAluno);
    router.patch('/aluno/<id>/status', _alterarStatus);
    router.patch('/aluno/<id>/senha', _redefinirSenha);
    router.delete('/aluno/<id>', _excluirAluno);
    return router;
  }

  // Tamanhos aceitos — espelham as colunas de `aluno` no schema.
  static const int _nomeMax = 150;
  static const int _telefoneMax = 20;
  static const int _emailMax = 255;

  /// Texto livre de saude, medido sem as pontas, em caracteres (code points).
  static const int _saudeMax = 500;

  static const int _limitPadrao = 20;
  static const int _limitMaximo = 100;

  /// Admin: nome, telefone, e-mail, CPF, nascimento e endereco.
  static const List<String> _editaveis = [
    'nome',
    'telefone',
    'email',
    'cpf',
    'data_nascimento',
    EnderecoDto.chave,
  ];

  /// Proprio aluno: telefone, endereco e saude.
  static const List<String> _editaveisDoAluno = [
    'telefone',
    EnderecoDto.chave,
    'restricao_medica',
    'observacao_saude',
  ];

  /// Campos de saude, editados so pelo proprio aluno.
  static const List<String> _chavesSaude = [
    'restricao_medica',
    'observacao_saude',
  ];

  /// Campos que o proprio aluno nao edita (academia). Recebem 403 sem
  /// gravar.
  static const List<String> _travadosDoAluno = [
    'nome',
    'email',
    'cpf',
    'data_nascimento',
    'senha',
  ];

  /// Chaves recusadas na criacao com 400: o endereco so entra como objeto
  /// `endereco`.
  static const Map<String, String> _recusadosNaCriacao = {
    'id_endereco': 'Envie o objeto endereco.',
  };

  Future<Response> _createAluno(Request req) async {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) {
      return _envelope(CodigoErro.tokenInvalido);
    }
    final negado = _negarSeNaoAdmin(identidade);
    if (negado != null) return negado;
    final payload = await _lerObjeto(req);
    if (payload == null) {
      return _envelope(CodigoErro.jsonInvalido);
    }

    // Saude e do proprio aluno: admin recebe 403 sem gravar.
    if (_chavesSaude.any(payload.containsKey)) {
      return _envelope(CodigoErro.acessoNegado);
    }

    final recusado = _recusadosNaCriacao.keys
        .where(payload.containsKey)
        .firstOrNull;
    if (recusado != null) {
      return _campoInvalido(recusado, _recusadosNaCriacao[recusado]!);
    }

    final cpf = _texto(payload['cpf']);
    final senha = _texto(payload['senha']);
    final nome = _texto(payload['nome']);
    final telefone = _texto(payload['telefone']);
    final email = _texto(payload['email']);
    final dataNascimentoBruta = _texto(payload['data_nascimento']);

    for (final obrigatorio in {
      'cpf': cpf,
      'senha': senha,
      'nome': nome,
      'telefone': telefone,
      'email': email,
      'data_nascimento': dataNascimentoBruta,
    }.entries) {
      if (obrigatorio.value == null) {
        return _envelope(CodigoErro.campoObrigatorio, campo: obrigatorio.key);
      }
    }

    final dataNascimento = _dataCivil(dataNascimentoBruta!);
    if (dataNascimento == null) {
      return _campoInvalido(
        'data_nascimento',
        'Deve ser uma data existente no formato AAAA-MM-DD, a partir de 1900.',
      );
    }

    final tamanhoInvalido = _validarTamanhos(
      nome: nome,
      telefone: telefone,
      email: email,
      senha: senha,
    );
    if (tamanhoInvalido != null) {
      return tamanhoInvalido;
    }

    final endereco = EnderecoDto.doCorpo(payload[EnderecoDto.chave]);

    return _executar(() async {
      final aluno = await _service.criar(
        identidade: identidade,
        cpf: cpf!,
        senha: senha!,
        nome: nome!,
        dataNascimento: dataNascimento,
        telefone: telefone!,
        email: email!,
        idAdminCriador: identidade.id,
        endereco: endereco,
      );
      return _json(201, _alunoJson(aluno));
    });
  }

  Future<Response> _buscarAlunoPorId(Request req, String id) {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) {
      return Future.value(_envelope(CodigoErro.tokenInvalido));
    }
    return _comId(id, (idAluno) async {
      // Papel aluno so chega aqui como dono: o service recusa os demais.
      if (identidade.papel == Papel.aluno) {
        final perfil = await _service.buscarPerfilProprio(
          idAluno,
          identidade: identidade,
        );
        return _json(200, _perfilJson(perfil.aluno, perfil.endereco));
      }
      final cadastro = await _service.buscarCadastro(
        idAluno,
        identidade: identidade,
      );
      return _json(200, _cadastroJson(cadastro.aluno, cadastro.endereco));
    });
  }

  Future<Response> _buscarAlunos(Request req) async {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) return _envelope(CodigoErro.tokenInvalido);
    final parametros = req.url.queryParameters;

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

    return _executar(() async {
      final pagina = await _service.buscarAlunos(
        identidade: identidade,
        limit: limit,
        offset: offset,
        ativo: ativo,
      );
      return _json(
        200,
        paginaToJson(
          itens: pagina.itens
              .map(
                (a) => {
                  ..._alunoJson(a),
                  'professor_nome': pagina.professores[a.idAluno],
                },
              )
              .toList(),
          limit: limit,
          offset: offset,
          total: pagina.total,
        ),
      );
    });
  }

  /// Admin edita nome, telefone, e-mail, CPF, nascimento e endereco. O
  /// proprio aluno edita telefone, endereco e saude; campo travado recebe 403
  /// sem gravar. Qualquer outra chave e recusada: ignorar faria o cliente
  /// achar que mudou.
  Future<Response> _atualizarAluno(Request req, String id) {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) {
      return Future.value(_envelope(CodigoErro.tokenInvalido));
    }
    return _comId(id, (idAluno) async {
      final negado = _negarSeNaoAdminOuDono(identidade, idAluno);
      if (negado != null) return negado;
      final payload = await _lerObjeto(req);
      if (payload == null) {
        return _envelope(CodigoErro.jsonInvalido);
      }

      final ehAdmin = identidade.papel == Papel.admin;
      if (!ehAdmin &&
          _travadosDoAluno.any((chave) => payload.containsKey(chave))) {
        return _envelope(CodigoErro.acessoNegado);
      }
      // Saude e so do proprio aluno: admin recebe 403 sem gravar.
      if (ehAdmin && _chavesSaude.any(payload.containsKey)) {
        return _envelope(CodigoErro.acessoNegado);
      }

      final formaInvalida = ehAdmin
          ? _validarEdicao(payload)
          : _validarEdicaoDoAluno(payload);
      if (formaInvalida != null) {
        return formaInvalida;
      }

      // Endereco invalido sobe ate o errorHandler, antes de qualquer gravacao.
      // `endereco: null` pede a remocao; ausente nao mexe.
      final nascimento = _texto(payload['data_nascimento']);
      final aluno = await _service.atualizar(
        idAluno,
        identidade: identidade,
        nome: _texto(payload['nome']),
        telefone: _texto(payload['telefone']),
        email: _texto(payload['email']),
        cpf: _texto(payload['cpf']),
        dataNascimento: nascimento == null ? null : _dataCivil(nascimento),
        endereco: EnderecoDto.doCorpo(payload[EnderecoDto.chave]),
        removerEndereco:
            payload.containsKey(EnderecoDto.chave) &&
            payload[EnderecoDto.chave] == null,
        restricaoMedica: _saudeDoCorpo(payload, 'restricao_medica'),
        observacaoSaude: _saudeDoCorpo(payload, 'observacao_saude'),
      );
      return _json(200, _alunoJson(aluno));
    });
  }

  /// Corpo `{ "status": false }` inativa; `{ "status": true }` reativa.
  Future<Response> _alterarStatus(Request req, String id) {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) {
      return Future.value(_envelope(CodigoErro.tokenInvalido));
    }
    final negado = _negarSeNaoAdmin(identidade);
    if (negado != null) return Future.value(negado);
    return _comId(id, (idAluno) async {
      final payload = await _lerObjeto(req);
      if (payload == null) {
        return _envelope(CodigoErro.jsonInvalido);
      }

      final status = payload['status'];
      if (status == null) {
        return _envelope(CodigoErro.campoObrigatorio, campo: 'status');
      }
      if (status is! bool) {
        return _campoInvalido('status', 'Deve ser true ou false.');
      }

      await _service.alterarStatus(
        idAluno,
        identidade: identidade,
        status: status,
      );
      return Response(204);
    });
  }

  /// Corpo `{ "senha": "..." }`. Responde 204 sem corpo; a senha nao volta
  /// nem vai para o log.
  Future<Response> _redefinirSenha(Request req, String id) {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) {
      return Future.value(_envelope(CodigoErro.tokenInvalido));
    }
    final negado = _negarSeNaoAdmin(identidade);
    if (negado != null) return Future.value(negado);
    return _comId(id, (idAluno) async {
      final payload = await _lerObjeto(req);
      if (payload == null) {
        return _envelope(CodigoErro.jsonInvalido);
      }

      final naoAceita = payload.keys
          .where((chave) => chave != 'senha')
          .firstOrNull;
      if (naoAceita != null) {
        return _campoInvalido(naoAceita, 'Envie apenas senha.');
      }

      final senha = _texto(payload['senha']);
      if (senha == null) {
        return _envelope(CodigoErro.campoObrigatorio, campo: 'senha');
      }
      final senhaInvalida = _validarTamanhos(senha: senha);
      if (senhaInvalida != null) return senhaInvalida;

      await _service.redefinirSenha(
        idAluno,
        identidade: identidade,
        senha: senha,
      );
      return Response(204);
    });
  }

  /// Exclusao real, com o endereco do aluno. Aluno com historico: 409
  /// `REGISTRO_EM_USO` e nada e apagado.
  Future<Response> _excluirAluno(Request req, String id) {
    final identidade = identidadeDaRequisicao(req);
    if (identidade == null) {
      return Future.value(_envelope(CodigoErro.tokenInvalido));
    }
    return _comId(id, (idAluno) async {
      await _service.excluir(idAluno, identidade: identidade);
      return Response(204);
    });
  }

  // --- Validacao de forma ---

  /// Papel checado antes de ler o corpo, para que quem nao e admin receba 403
  /// mesmo com corpo invalido. A regra continua em `exigirAdmin`.
  Response? _negarSeNaoAdmin(Identidade identidade) {
    try {
      exigirAdmin(identidade);
      return null;
    } on AcessoNegado {
      return _envelope(CodigoErro.acessoNegado);
    }
  }

  /// Dono ou admin, checado antes de ler o corpo. A regra continua em
  /// `AlunoService.exigirAdminOuDono`.
  Response? _negarSeNaoAdminOuDono(Identidade identidade, int idAluno) {
    try {
      AlunoService.exigirAdminOuDono(identidade, idAluno);
      return null;
    } on AcessoNegado {
      return _envelope(CodigoErro.acessoNegado);
    }
  }

  /// Proprio aluno: telefone, endereco e saude. Chave fora disso, corpo vazio
  /// ou telefone em branco sao recusados; `endereco: null` remove o endereco.
  /// Depois, os tamanhos.
  Response? _validarEdicaoDoAluno(Map<String, dynamic> payload) {
    final naoEditavel = payload.keys
        .where((chave) => !_editaveisDoAluno.contains(chave))
        .firstOrNull;
    if (naoEditavel != null) {
      return _campoInvalido(
        naoEditavel,
        'Nao pode ser alterado por esta rota. '
        'Editaveis: ${_editaveisDoAluno.join(', ')}.',
      );
    }

    if (payload.isEmpty) {
      return _envelope(
        CodigoErro.campoObrigatorio,
        mensagem: 'Informe ao menos um campo: ${_editaveisDoAluno.join(', ')}.',
      );
    }

    if (payload.containsKey('telefone') &&
        _texto(payload['telefone']) == null) {
      return _campoInvalido('telefone', 'Deve ser um texto nao vazio.');
    }

    final saude = _validarSaude(payload);
    if (saude != null) return saude;

    return _validarTamanhos(telefone: _texto(payload['telefone']));
  }

  /// Texto ou nulo, sem as pontas, de ate [_saudeMax] caracteres.
  Response? _validarSaude(Map<String, dynamic> payload) {
    for (final chave in _chavesSaude) {
      if (!payload.containsKey(chave)) continue;
      final valor = payload[chave];
      if (valor != null && valor is! String) {
        return _campoInvalido(chave, 'Deve ser um texto ou nulo.');
      }
      if (valor is String && valor.trim().runes.length > _saudeMax) {
        return _campoInvalido(chave, 'Deve ter ate $_saudeMax caracteres.');
      }
    }
    return null;
  }

  /// Valor de saude para o service: ausente vira `null` (nao muda), nulo ou
  /// em branco vira `''` (limpa), texto vem sem as pontas.
  String? _saudeDoCorpo(Map<String, dynamic> payload, String chave) {
    if (!payload.containsKey(chave)) return null;
    final valor = payload[chave];
    return valor is String ? valor.trim() : '';
  }

  /// Usada pelo admin. Chaves fora de [_editaveis], corpo vazio, valor de
  /// texto vazio e data fora de `AAAA-MM-DD` sao recusados; `endereco: null`
  /// remove o endereco. Depois, os tamanhos. CPF e e-mail sao validados no
  /// service.
  Response? _validarEdicao(Map<String, dynamic> payload) {
    final naoEditavel = payload.keys
        .where((chave) => !_editaveis.contains(chave))
        .firstOrNull;
    if (naoEditavel != null) {
      return _campoInvalido(
        naoEditavel,
        'Nao pode ser alterado por esta rota. '
        'Editaveis: ${_editaveis.join(', ')}.',
      );
    }

    if (payload.isEmpty) {
      return _envelope(
        CodigoErro.campoObrigatorio,
        mensagem: 'Informe ao menos um campo: ${_editaveis.join(', ')}.',
      );
    }

    // `null` ou "" nao apagam um campo NOT NULL.
    final vazio = payload.keys
        .where((chave) => chave != EnderecoDto.chave)
        .where((chave) => _texto(payload[chave]) == null)
        .firstOrNull;
    if (vazio != null) {
      return _campoInvalido(vazio, 'Deve ser um texto nao vazio.');
    }

    final nascimento = _texto(payload['data_nascimento']);
    if (nascimento != null && _dataCivil(nascimento) == null) {
      return _campoInvalido(
        'data_nascimento',
        'Deve ser uma data existente no formato AAAA-MM-DD, a partir de 1900.',
      );
    }

    return _validarTamanhos(
      nome: _texto(payload['nome']),
      telefone: _texto(payload['telefone']),
      email: _texto(payload['email']),
    );
  }

  /// Confere so os campos informados. Nome, telefone e e-mail sao medidos
  /// sem os espacos das pontas, como serao gravados.
  Response? _validarTamanhos({
    String? nome,
    String? telefone,
    String? email,
    String? senha,
  }) {
    if (nome != null && nome.trim().length > _nomeMax) {
      return _campoInvalido('nome', 'Deve ter de 1 a $_nomeMax caracteres.');
    }
    if (telefone != null && telefone.trim().length > _telefoneMax) {
      return _campoInvalido(
        'telefone',
        'Deve ter ate $_telefoneMax caracteres.',
      );
    }
    if (telefone != null && !RegraTelefone.valido(telefone)) {
      return _campoInvalido(
        'telefone',
        'Deve ter de 10 a 11 digitos, com DDD.',
      );
    }
    if (email != null && email.trim().length > _emailMax) {
      return _campoInvalido('email', 'Deve ter ate $_emailMax caracteres.');
    }
    if (senha != null) {
      final motivo = RegraSenha.validar(senha);
      if (motivo != null) return _campoInvalido('senha', motivo.mensagem);
    }
    return null;
  }

  static final RegExp _formatoData = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static const int _anoMinimoNascimento = 1900;

  /// Data `AAAA-MM-DD` estrita e existente no calendario
  DateTime? _dataCivil(String bruto) {
    if (!_formatoData.hasMatch(bruto)) return null;

    final data = DateTime.tryParse(bruto);
    if (data == null) return null;
    // Piso de ano, como o app (validadores de nascimento).
    if (data.year < _anoMinimoNascimento) return null;

    String dois(int n) => n.toString().padLeft(2, '0');
    final normalizada =
        '${data.year.toString().padLeft(4, '0')}-'
        '${dois(data.month)}-${dois(data.day)}';

    return normalizada == bruto ? data : null;
  }

  /// Texto preenchido, ou `null` se ausente, em branco ou nao texto.
  String? _texto(Object? valor) {
    if (valor is! String) return null;
    return valor.trim().isEmpty ? null : valor;
  }

  /// Ausente vira [padrao]; presente e nao inteiro vira `null` (400).
  /// `?limit=` vazio conta como presente: o cliente mandou algo errado.
  int? _parametroInteiro(String? bruto, {required int padrao}) =>
      bruto == null ? padrao : int.tryParse(bruto);

  /// O corpo como objeto JSON, ou `null` se nao for um.
  Future<Map<String, dynamic>?> _lerObjeto(Request req) async {
    try {
      final corpo = jsonDecode(await req.readAsString());
      return corpo is Map<String, dynamic> ? corpo : null;
    } on FormatException {
      return null;
    }
  }

  // --- Resposta ---

  /// Converte o `<id>` da rota e executa [acao] com o tratamento de erro
  /// comum.
  Future<Response> _comId(
    String id,
    Future<Response> Function(int idAluno) acao,
  ) {
    final idAluno = int.tryParse(id);
    if (idAluno == null) {
      return Future.value(_campoInvalido('id', 'Deve ser um numero inteiro.'));
    }
    return _executar(() => acao(idAluno));
  }

  /// Unico ponto que converte excecao em resposta HTTP.
  Future<Response> _executar(Future<Response> Function() acao) async {
    try {
      return await acao();
    } catch (erro, stackTrace) {
      // Erro de endereco sobe ate o errorHandler.
      if (erro is EnderecoInvalido) rethrow;
      return switch (erro) {
        AcessoNegado() => _envelope(CodigoErro.acessoNegado),
        AlunoException(:final codigo, :final campo) => _envelope(
          codigo,
          campo: campo,
        ),
        pg.ServerException() => _erroDoBanco(erro, stackTrace),
        _ => _erroInterno(erro, stackTrace),
      };
    }
  }

  /// Falha do banco pelo tradutor unico; sem mapeamento, 500.
  Response _erroDoBanco(pg.ServerException erro, StackTrace stackTrace) {
    final codigo = traduzirErroBanco(erro);
    if (codigo == null) {
      return _erroInterno(erro, stackTrace);
    }
    return _envelope(codigo, campo: _campoDe(codigo));
  }

  /// A excecao vai so para o log, e so o sqlstate e a constraint entram nele:
  /// o `toString` do `ServerException` traz `detail`, que pode conter o valor
  /// da chave (CPF, e-mail), e o `DriftWrappedException` embrulha o erro com
  /// o SQL. O cliente recebe apenas o codigo.
  Response _erroInterno(Object erro, StackTrace stackTrace) {
    // ignore: avoid_print
    print(resumoDaFalhaParaLog(erro));
    // ignore: avoid_print
    print(stackTrace);
    return _envelope(CodigoErro.erroInterno);
  }

  /// Envelope `{ codigo, mensagem, campo? }`. [mensagem] substitui a de apoio quando o erro pede detalhe.
  Response _envelope(CodigoErro codigo, {String? campo, String? mensagem}) =>
      _json(statusHttp(codigo), {
        'codigo': codigo.valor,
        'mensagem': mensagem ?? _mensagemDeApoio(codigo),
        'campo': ?campo,
      });

  Response _campoInvalido(String campo, String mensagem) =>
      _envelope(CodigoErro.campoInvalido, campo: campo, mensagem: mensagem);

  Response _json(int status, Object corpo) => Response(
    status,
    body: jsonEncode(corpo),
    headers: {'Content-Type': 'application/json'},
  );

  String _mensagemDeApoio(CodigoErro codigo) => switch (codigo) {
    CodigoErro.cpfInvalido => 'CPF em formato invalido.',
    CodigoErro.emailInvalido => 'E-mail em formato invalido.',
    CodigoErro.cpfEmUso => 'CPF ja cadastrado.',
    CodigoErro.emailEmUso => 'E-mail ja cadastrado.',
    CodigoErro.dataNascimentoInvalida =>
      'Data de nascimento deve ser anterior a hoje.',
    CodigoErro.tokenInvalido => 'Autenticacao necessaria.',
    CodigoErro.acessoNegado => 'Acesso negado.',
    CodigoErro.registroNaoEncontrado => 'Aluno nao encontrado.',
    CodigoErro.registroEmUso =>
      'Aluno possui historico e nao pode ser excluido. Inative-o.',
    CodigoErro.jsonInvalido => 'Corpo da requisicao nao e um JSON valido.',
    CodigoErro.campoObrigatorio => 'Campo obrigatorio ausente.',
    CodigoErro.campoInvalido => 'Campo em formato invalido.',
    CodigoErro.erroInterno => 'Erro interno no servidor.',
    _ => 'Requisicao rejeitada.',
  };

  String? _campoDe(CodigoErro codigo) => switch (codigo) {
    CodigoErro.cpfEmUso || CodigoErro.cpfInvalido => 'cpf',
    CodigoErro.emailEmUso || CodigoErro.emailInvalido => 'email',
    CodigoErro.dataNascimentoInvalida => 'data_nascimento',
    _ => null,
  };

  /// Perfil do proprio aluno: CPF, nascimento, saude e endereco. So o GET do
  /// dono usa.
  Map<String, dynamic> _perfilJson(AlunoData aluno, EnderecoData? endereco) =>
      alunoPerfilToJson(
        idAluno: aluno.idAluno,
        nome: aluno.nome,
        email: aluno.email,
        telefone: aluno.telefone,
        status: aluno.status,
        cpf: aluno.cpf,
        dataNascimento: _dataIso(aluno.dataNascimento),
        dataCadastro: _dataIso(aluno.dataCadastro),
        restricaoMedica: aluno.restricaoMedica,
        observacaoSaude: aluno.observacaoSaude,
        endereco: endereco == null ? null : _enderecoDto(endereco),
      );

  /// Cadastro lido pelo admin: CPF, nascimento e endereco, sem saude.
  Map<String, dynamic> _cadastroJson(AlunoData aluno, EnderecoData? endereco) =>
      alunoCadastroToJson(
        idAluno: aluno.idAluno,
        nome: aluno.nome,
        email: aluno.email,
        telefone: aluno.telefone,
        status: aluno.status,
        cpf: aluno.cpf,
        dataNascimento: _dataIso(aluno.dataNascimento),
        dataCadastro: _dataIso(aluno.dataCadastro),
        endereco: endereco == null ? null : _enderecoDto(endereco),
      );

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

  /// `AAAA-MM-DD`, o formato do corpo de criacao.
  static String _dataIso(PgDate data) =>
      '${data.year.toString().padLeft(4, '0')}-'
      '${data.month.toString().padLeft(2, '0')}-'
      '${data.day.toString().padLeft(2, '0')}';

  /// Toda resposta com aluno passa por aqui: o DTO e um so.
  Map<String, dynamic> _alunoJson(AlunoData aluno) => alunoToPublicJson(
    idAluno: aluno.idAluno,
    nome: aluno.nome,
    email: aluno.email,
    telefone: aluno.telefone,
    status: aluno.status,
  );
}

/// Linha de log de uma falha inesperada: so o sqlstate e o nome da
/// constraint, quando existirem. Publica para teste.
String resumoDaFalhaParaLog(Object erro) {
  final causa = erro is DriftWrappedException ? erro.cause : erro;
  final partes = <String>['Erro em /aluno'];
  if (causa is pg.ServerException) {
    if (causa.code != null) {
      partes.add('sqlstate=${causa.code}');
    }
    if (causa.constraintName != null) {
      partes.add('constraint=${causa.constraintName}');
    }
  }
  return partes.join(' ');
}
