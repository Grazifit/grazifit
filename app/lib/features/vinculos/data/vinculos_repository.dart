import 'package:shared/dtos/vinculo_dto.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

/// Situação do vínculo no filtro de `GET /vinculos`.
enum StatusVinculo {
  ativo('ativo'),
  encerrado('encerrado');

  const StatusVinculo(this.valor);

  final String valor;
}

/// Uma página da API (`itens` e `total` do filtro inteiro).
class PaginaVinculos<T> {
  const PaginaVinculos({required this.itens, required this.total});

  final List<T> itens;
  final int total;
}

abstract class VinculosRepository {
  /// `GET /vinculos`: o admin vê todos; o professor, só os dele.
  Future<PaginaVinculos<VinculoDto>> listar({
    StatusVinculo? status,
    String busca = '',
    int limit = 20,
    int offset = 0,
  });

  /// Vínculos ativos do professor logado (`status=ativo`), todas as páginas.
  Future<List<VinculoDto>> listarMeusAlunos({String busca = ''});

  /// `POST /vinculos`. O professor não envia [idProfessor].
  Future<VinculoDto> criar({required int idAluno, int? idProfessor});

  /// `POST /vinculos/<id>/encerrar` (só admin).
  Future<VinculoDto> encerrar(int idVinculo);

  /// `GET /vinculos/disponiveis`: alunos ativos sem vínculo ativo.
  Future<PaginaVinculos<AlunoDisponivelDto>> disponiveis({
    String busca = '',
    int limit = 20,
    int offset = 0,
  });

  /// `GET /vinculos/inativos` (só professor), todas as páginas.
  Future<List<AlunoInativoDto>> listarInativos();

  /// `GET /vinculos/alunos/<id>`: dados e saúde (só leitura) do vinculado.
  Future<AlunoVinculadoDto> detalhe(int idAluno);
}

class VinculosRepositoryHttp implements VinculosRepository {
  const VinculosRepositoryHttp(this._api);

  final ApiClient _api;

  static const _limiteMaximo = 100;

  @override
  Future<PaginaVinculos<VinculoDto>> listar({
    StatusVinculo? status,
    String busca = '',
    int limit = 20,
    int offset = 0,
  }) async {
    final json = await _api.get(
      '/vinculos',
      query: {
        'status': ?status?.valor,
        if (busca.trim().isNotEmpty) 'busca': busca.trim(),
        'limit': '$limit',
        'offset': '$offset',
      },
    );
    return _pagina(json, VinculoDto.fromJson);
  }

  @override
  Future<List<VinculoDto>> listarMeusAlunos({String busca = ''}) => _todas(
    (offset) => listar(
      status: StatusVinculo.ativo,
      busca: busca,
      limit: _limiteMaximo,
      offset: offset,
    ),
  );

  @override
  Future<VinculoDto> criar({required int idAluno, int? idProfessor}) async =>
      _ler(
        await _api.post('/vinculos', {
          'id_aluno': idAluno,
          'id_professor': ?idProfessor,
        }),
        VinculoDto.fromJson,
      );

  @override
  Future<VinculoDto> encerrar(int idVinculo) async => _ler(
    await _api.post('/vinculos/$idVinculo/encerrar', const <String, Object>{}),
    VinculoDto.fromJson,
  );

  @override
  Future<PaginaVinculos<AlunoDisponivelDto>> disponiveis({
    String busca = '',
    int limit = 20,
    int offset = 0,
  }) async {
    final json = await _api.get(
      '/vinculos/disponiveis',
      query: {
        if (busca.trim().isNotEmpty) 'busca': busca.trim(),
        'limit': '$limit',
        'offset': '$offset',
      },
    );
    return _pagina(json, AlunoDisponivelDto.fromJson);
  }

  @override
  Future<List<AlunoInativoDto>> listarInativos() => _todas((offset) async {
    final json = await _api.get(
      '/vinculos/inativos',
      query: {'limit': '$_limiteMaximo', 'offset': '$offset'},
    );
    return _pagina(json, AlunoInativoDto.fromJson);
  });

  @override
  Future<AlunoVinculadoDto> detalhe(int idAluno) async => _ler(
    await _api.get('/vinculos/alunos/$idAluno'),
    AlunoVinculadoDto.fromJson,
  );

  /// Junta as páginas até alcançar o `total`.
  Future<List<T>> _todas<T>(
    Future<PaginaVinculos<T>> Function(int offset) buscar,
  ) async {
    final itens = <T>[];
    while (true) {
      final pagina = await buscar(itens.length);
      itens.addAll(pagina.itens);
      if (pagina.itens.isEmpty || itens.length >= pagina.total) return itens;
    }
  }

  PaginaVinculos<T> _pagina<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) ler,
  ) {
    try {
      final itens = ((json['itens'] as List<dynamic>?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map(ler)
          .toList();
      return PaginaVinculos(
        itens: itens,
        total: (json['total'] as int?) ?? itens.length,
      );
    } on TypeError {
      throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
    }
  }

  T _ler<T>(Map<String, dynamic> json, T Function(Map<String, dynamic>) ler) {
    try {
      return ler(json);
    } on TypeError {
      throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
    }
  }
}
