import 'package:grazifit_backend/database/database.dart';
import 'package:grazifit_backend/features/vinculos/vinculo_repository.dart';
import 'package:shared/dtos/vinculo_dto.dart';

class AlunoFalso {
  AlunoFalso(this.nome, {this.ativo = true, this.diasSemAcesso});
  final String nome;
  final bool ativo;

  /// Nulo = nunca acessou.
  final int? diasSemAcesso;
}

class VinculoFalso {
  VinculoFalso(this.id, this.idProfessor, this.idAluno, {this.ativo = true});
  final int id;
  final int idProfessor;
  final int idAluno;
  bool ativo;
  String? dataFim;
}

/// Repositorio em memoria com as mesmas regras de filtro do SQL.
class VinculoRepositoryFalso implements VinculoRepository {
  final alunos = <int, AlunoFalso>{};
  final professores = <int, ({String nome, bool ativo})>{};
  final vinculos = <VinculoFalso>[];
  static const hoje = '2026-11-30';

  int escritas = 0;
  int? professorPedidoNaListagem;
  int? professorPedidoNosInativos;

  @override
  GraziDatabase get db => throw UnimplementedError();

  VinculoDto _dto(VinculoFalso v) => VinculoDto(
    idVinculo: v.id,
    idProfessor: v.idProfessor,
    professorNome: professores[v.idProfessor]!.nome,
    idAluno: v.idAluno,
    alunoNome: alunos[v.idAluno]!.nome,
    dataInicio: '2026-01-10',
    dataFim: v.dataFim,
    status: v.ativo,
    ultimaAvaliacao: null,
  );

  ({List<T> itens, int total}) _pagina<T>(
    List<T> todos,
    int limit,
    int offset,
  ) => (itens: todos.skip(offset).take(limit).toList(), total: todos.length);

  @override
  Future<({List<VinculoDto> itens, int total})> listar({
    int? idProfessor,
    bool? ativo,
    String? busca,
    required int limit,
    required int offset,
  }) async {
    professorPedidoNaListagem = idProfessor;
    final todos = vinculos
        .where((v) => idProfessor == null || v.idProfessor == idProfessor)
        .where((v) => ativo == null || v.ativo == ativo)
        .map(_dto)
        .where(
          (d) =>
              busca == null ||
              d.alunoNome.toLowerCase().contains(busca.toLowerCase()) ||
              d.professorNome.toLowerCase().contains(busca.toLowerCase()),
        )
        .toList();
    return _pagina(todos, limit, offset);
  }

  @override
  Future<VinculoDto?> buscarPorId(int idVinculo) async {
    final v = vinculos.where((v) => v.id == idVinculo).firstOrNull;
    return v == null ? null : _dto(v);
  }

  @override
  Future<bool?> alunoAtivo(int idAluno) async => alunos[idAluno]?.ativo;

  @override
  Future<bool?> professorAtivo(int idProfessor) async =>
      professores[idProfessor]?.ativo;

  @override
  Future<bool> alunoTemVinculoAtivo(int idAluno) async =>
      vinculos.any((v) => v.idAluno == idAluno && v.ativo);

  @override
  Future<bool> professorTemVinculoAtivo(int idProfessor, int idAluno) async =>
      vinculos.any(
        (v) => v.idProfessor == idProfessor && v.idAluno == idAluno && v.ativo,
      );

  @override
  Future<VinculoDto> criar({
    required int idProfessor,
    required int idAluno,
  }) async {
    escritas++;
    final v = VinculoFalso(vinculos.length + 1, idProfessor, idAluno);
    vinculos.add(v);
    return _dto(v);
  }

  @override
  Future<VinculoDto?> encerrar(int idVinculo) async {
    final v = vinculos.where((v) => v.id == idVinculo && v.ativo).firstOrNull;
    if (v == null) return null;
    escritas++;
    v
      ..ativo = false
      ..dataFim = hoje;
    return _dto(v);
  }

  @override
  Future<({List<AlunoDisponivelDto> itens, int total})> disponiveis({
    String? busca,
    required int limit,
    required int offset,
  }) async {
    final ids =
        alunos.keys
            .where((id) => alunos[id]!.ativo)
            .where((id) => !vinculos.any((v) => v.idAluno == id && v.ativo))
            .where(
              (id) =>
                  busca == null ||
                  alunos[id]!.nome.toLowerCase().contains(busca.toLowerCase()),
            )
            .toList()
          ..sort((a, b) => alunos[a]!.nome.compareTo(alunos[b]!.nome));
    return _pagina(
      [
        for (final id in ids)
          AlunoDisponivelDto(idAluno: id, nome: alunos[id]!.nome),
      ],
      limit,
      offset,
    );
  }

  @override
  Future<({List<AlunoInativoDto> itens, int total})> inativos(
    int idProfessor, {
    required int limit,
    required int offset,
  }) async {
    professorPedidoNosInativos = idProfessor;
    final todos = [
      for (final v in vinculos)
        if (v.idProfessor == idProfessor && v.ativo)
          if (alunos[v.idAluno]!.diasSemAcesso case final dias
              when dias == null || dias >= 30)
            AlunoInativoDto(
              idAluno: v.idAluno,
              nome: alunos[v.idAluno]!.nome,
              diasSemAcesso: dias,
            ),
    ];
    return _pagina(todos, limit, offset);
  }

  @override
  Future<AlunoVinculadoDto?> alunoVinculado(
    int idProfessor,
    int idAluno,
  ) async {
    if (!await professorTemVinculoAtivo(idProfessor, idAluno)) return null;
    return AlunoVinculadoDto(
      idAluno: idAluno,
      nome: alunos[idAluno]!.nome,
      restricaoMedica: 'Asma',
      observacaoSaude: 'Evitar impacto',
      vinculoDesde: '2026-01-10',
      ultimaAvaliacao: '2026-11-01',
      imc: 22.86,
      ultimoPeso: 70,
      ultimaAltura: 1.75,
    );
  }

  @override
  Future<Map<int, String>> professorAtivoPorAluno(List<int> idsAluno) async => {
    for (final v in vinculos)
      if (v.ativo && idsAluno.contains(v.idAluno))
        v.idAluno: professores[v.idProfessor]!.nome,
  };
}
