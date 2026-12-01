import 'dart:convert';

import 'package:grazifit_backend/features/avaliacoes/avaliacao_controller.dart';
import 'package:grazifit_backend/features/avaliacoes/avaliacao_repository.dart';
import 'package:grazifit_backend/features/avaliacoes/avaliacao_service.dart';
import 'package:grazifit_backend/features/vinculos/vinculo_service.dart';
import 'package:grazifit_backend/shared/autorizacao/identidade.dart';
import 'package:grazifit_backend/shared/middleware/identidade_middleware.dart';
import 'package:shared/dtos/avaliacao_serializer.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

/// Escopo fixo: professor 10 vinculado ao aluno 1.
class _EscopoFalso implements VinculoService {
  final consultas = <(int, int)>[];

  @override
  Future<bool> professorTemVinculoAtivo(int idProfessor, int idAluno) async {
    consultas.add((idProfessor, idAluno));
    return idProfessor == 10 && idAluno == 1;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('nao usado neste teste');
}

class _RepositorioFalso implements AvaliacaoRepository {
  int gravacoes = 0;

  AvaliacaoDto _dto(int id) => AvaliacaoDto(
    idAvaliacao: 1,
    idAluno: id,
    dataAvaliacao: '2026-11-30',
    peso: 70,
    altura: 1.75,
    imc: 22.86,
  );

  @override
  Future<AvaliacaoDto> salvarHoje(
    int id, {
    required double peso,
    required double altura,
    String? observacao,
  }) async {
    gravacoes++;
    return _dto(id);
  }

  @override
  Future<AvaliacaoDto?> atual(int id) async => _dto(id);

  @override
  Future<({List<AvaliacaoDto> itens, int total})> listar(
    int id, {
    required int limit,
    required int offset,
  }) async => (itens: [_dto(id)], total: 1);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('nao usado neste teste');
}

void main() {
  late _EscopoFalso escopo;
  late _RepositorioFalso repo;
  late Handler handler;
  const professorVinculado = Identidade(id: 10, papel: Papel.professor);
  const outroProfessor = Identidade(id: 11, papel: Papel.professor);

  setUp(() {
    escopo = _EscopoFalso();
    repo = _RepositorioFalso();
    handler = AvaliacaoController(AvaliacaoService(repo, vinculos: escopo))
        .router
        .call;
  });

  Future<Response> chamar(
    String metodo,
    String caminho,
    Identidade como, {
    Object? corpo,
  }) async => handler(
    Request(
      metodo,
      Uri.parse('http://localhost$caminho'),
      body: corpo == null ? null : jsonEncode(corpo),
      context: {chaveIdentidadeContexto: como},
    ),
  );

  test('professor salva a avaliacao de hoje do aluno vinculado: 200', () async {
    final r = await chamar(
      'POST',
      '/aluno/1/avaliacoes/hoje',
      professorVinculado,
      corpo: {'peso': 70, 'altura': 1.75},
    );
    expect(r.statusCode, 200);
    expect(repo.gravacoes, 1);
    expect(escopo.consultas, [(10, 1)]);
  });

  test('professor le atual e historico do aluno vinculado', () async {
    expect(
      (await chamar(
        'GET',
        '/aluno/1/avaliacoes/atual',
        professorVinculado,
      )).statusCode,
      200,
    );
    expect(
      (await chamar(
        'GET',
        '/aluno/1/avaliacoes',
        professorVinculado,
      )).statusCode,
      200,
    );
  });

  test('professor sem vinculo com o aluno recebe 403 e nada grava', () async {
    for (final (quem, aluno) in [
      (outroProfessor, 1),
      (professorVinculado, 2),
    ]) {
      final r = await chamar(
        'POST',
        '/aluno/$aluno/avaliacoes/hoje',
        quem,
        corpo: {'peso': 70, 'altura': 1.75},
      );
      expect(r.statusCode, 403);
      final corpo = jsonDecode(await r.readAsString()) as Map<String, dynamic>;
      expect(corpo['codigo'], 'ACESSO_NEGADO');
      expect(
        (await chamar(
          'GET',
          '/aluno/$aluno/avaliacoes/atual',
          quem,
        )).statusCode,
        403,
      );
      expect(
        (await chamar('GET', '/aluno/$aluno/avaliacoes', quem)).statusCode,
        403,
      );
    }
    expect(repo.gravacoes, 0);
  });

  test('admin e o proprio aluno seguem sem consultar o escopo', () async {
    const admin = Identidade(id: 1, papel: Papel.admin);
    const aluno = Identidade(id: 2, papel: Papel.aluno);
    expect(
      (await chamar('GET', '/aluno/2/avaliacoes/atual', admin)).statusCode,
      200,
    );
    expect(
      (await chamar('GET', '/aluno/2/avaliacoes/atual', aluno)).statusCode,
      200,
    );
    expect(
      (await chamar('GET', '/aluno/3/avaliacoes/atual', aluno)).statusCode,
      403,
    );
    expect(escopo.consultas, isEmpty);
  });

  test('sem resolvedor de escopo o professor e sempre negado', () async {
    final service = AvaliacaoService(repo);
    await expectLater(
      service.atual(professorVinculado, 1),
      throwsA(isA<AcessoNegado>()),
    );
  });
}
