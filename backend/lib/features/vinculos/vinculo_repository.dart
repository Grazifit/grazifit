import 'package:drift/drift.dart';
import 'package:shared/dtos/vinculo_dto.dart';

import '../../database/database.dart';

/// Unico ponto que escreve em `vinculo_professor_aluno`. Le `aluno`,
/// `professor` e `avaliacao` so para montar as respostas. Erro do banco
/// sobe cru para o tradutor unico.
class VinculoRepository {
  VinculoRepository(this.db);
  final GraziDatabase db;

  // Mesmo "hoje" da avaliacao, independente do fuso da sessao.
  static const _hoje =
      "(statement_timestamp() AT TIME ZONE 'America/Sao_Paulo')::date";

  static const _colunas =
      'v.id_vinculo, v.id_professor, p.nome AS professor_nome, v.id_aluno, '
      'a.nome AS aluno_nome, '
      "to_char(v.data_inicio, 'YYYY-MM-DD') AS data_inicio, "
      "to_char(v.data_fim, 'YYYY-MM-DD') AS data_fim, v.status, "
      "(SELECT to_char(max(av.data_avaliacao), 'YYYY-MM-DD') FROM avaliacao av "
      'WHERE av.id_aluno = v.id_aluno) AS ultima_avaliacao';

  static const _origem =
      'FROM vinculo_professor_aluno v '
      'JOIN professor p ON p.id_professor = v.id_professor '
      'JOIN aluno a ON a.id_aluno = v.id_aluno';

  /// Padrao de ILIKE com `%`, `_` e `\` da busca tratados como texto.
  static String padraoBusca(String busca) {
    final escapado = busca
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
    return '%$escapado%';
  }

  /// [idProfessor] nulo lista de todos os professores; [ativo] nulo, ativos e
  /// encerrados. [busca] filtra pelo nome do aluno ou do professor.
  Future<({List<VinculoDto> itens, int total})> listar({
    int? idProfessor,
    bool? ativo,
    String? busca,
    required int limit,
    required int offset,
  }) => db.transaction(() async {
    await db.customStatement('SET TRANSACTION ISOLATION LEVEL REPEATABLE READ');
    final filtros = <String>[];
    final variaveis = <Variable>[];
    if (idProfessor != null) {
      variaveis.add(Variable.withInt(idProfessor));
      filtros.add('v.id_professor = \$${variaveis.length}');
    }
    if (ativo != null) {
      variaveis.add(Variable.withBool(ativo));
      filtros.add('v.status = \$${variaveis.length}');
    }
    if (busca != null) {
      variaveis.add(Variable.withString(padraoBusca(busca)));
      final n = variaveis.length;
      filtros.add('(a.nome ILIKE \$$n OR p.nome ILIKE \$$n)');
    }
    final where = filtros.isEmpty ? '' : ' WHERE ${filtros.join(' AND ')}';
    final total = await db
        .customSelect(
          'SELECT count(*) AS total $_origem$where',
          variables: variaveis,
        )
        .getSingle();
    final n = variaveis.length;
    final rows = await db
        .customSelect(
          'SELECT $_colunas $_origem$where '
          'ORDER BY v.status DESC, a.nome, v.id_vinculo '
          'LIMIT \$${n + 1} OFFSET \$${n + 2}',
          variables: [
            ...variaveis,
            Variable.withInt(limit),
            Variable.withInt(offset),
          ],
        )
        .get();
    return (
      itens: rows.map(_vinculo).toList(),
      total: total.read<int>('total'),
    );
  });

  Future<VinculoDto?> buscarPorId(int idVinculo) async {
    final row = await db
        .customSelect(
          'SELECT $_colunas $_origem WHERE v.id_vinculo = \$1',
          variables: [Variable.withInt(idVinculo)],
        )
        .getSingleOrNull();
    return row == null ? null : _vinculo(row);
  }

  /// `null` quando o aluno nao existe; senao, se esta ativo.
  Future<bool?> alunoAtivo(int idAluno) =>
      _status('SELECT status FROM aluno WHERE id_aluno = \$1', idAluno);

  /// `null` quando o professor nao existe; senao, se esta ativo.
  Future<bool?> professorAtivo(int idProfessor) => _status(
    'SELECT status FROM professor WHERE id_professor = \$1',
    idProfessor,
  );

  Future<bool?> _status(String sql, int id) async {
    final row = await db
        .customSelect(sql, variables: [Variable.withInt(id)])
        .getSingleOrNull();
    return row?.read<bool>('status');
  }

  Future<bool> alunoTemVinculoAtivo(int idAluno) async {
    final row = await db
        .customSelect(
          'SELECT 1 AS um FROM vinculo_professor_aluno '
          'WHERE id_aluno = \$1 AND status LIMIT 1',
          variables: [Variable.withInt(idAluno)],
        )
        .getSingleOrNull();
    return row != null;
  }

  Future<bool> professorTemVinculoAtivo(int idProfessor, int idAluno) async {
    final row = await db
        .customSelect(
          'SELECT 1 AS um FROM vinculo_professor_aluno '
          'WHERE id_professor = \$1 AND id_aluno = \$2 AND status LIMIT 1',
          variables: [Variable.withInt(idProfessor), Variable.withInt(idAluno)],
        )
        .getSingleOrNull();
    return row != null;
  }

  /// O indice `uq_vinculo_aluno_ativo` recusa o segundo vinculo ativo mesmo
  /// numa corrida entre duas criacoes.
  Future<VinculoDto> criar({required int idProfessor, required int idAluno}) =>
      db.transaction(() async {
        final rows = await db.customWriteReturning(
          'INSERT INTO vinculo_professor_aluno (id_professor, id_aluno, data_inicio) '
          'VALUES (\$1, \$2, $_hoje) RETURNING id_vinculo',
          variables: [Variable.withInt(idProfessor), Variable.withInt(idAluno)],
          updates: {},
        );
        return (await buscarPorId(rows.single.read<int>('id_vinculo')))!;
      });

  /// Encerra so vinculo ativo; `null` quando nao ha vinculo ativo com o id.
  /// `GREATEST` mantem `ck_vinculo_periodo` se `data_inicio` estiver no futuro.
  Future<VinculoDto?> encerrar(int idVinculo) => db.transaction(() async {
    final rows = await db.customWriteReturning(
      'UPDATE vinculo_professor_aluno '
      'SET status = FALSE, data_fim = GREATEST($_hoje, data_inicio) '
      'WHERE id_vinculo = \$1 AND status RETURNING id_vinculo',
      variables: [Variable.withInt(idVinculo)],
      updates: {},
    );
    if (rows.isEmpty) return null;
    return buscarPorId(idVinculo);
  });

  /// Alunos ativos sem vinculo ativo, em ordem alfabetica.
  Future<({List<AlunoDisponivelDto> itens, int total})> disponiveis({
    String? busca,
    required int limit,
    required int offset,
  }) => db.transaction(() async {
    await db.customStatement('SET TRANSACTION ISOLATION LEVEL REPEATABLE READ');
    final variaveis = <Variable>[
      if (busca != null) Variable.withString(padraoBusca(busca)),
    ];
    final where =
        'WHERE a.status AND NOT EXISTS (SELECT 1 FROM vinculo_professor_aluno v '
        'WHERE v.id_aluno = a.id_aluno AND v.status)'
        '${busca == null ? '' : r' AND a.nome ILIKE $1'}';
    final total = await db
        .customSelect(
          'SELECT count(*) AS total FROM aluno a $where',
          variables: variaveis,
        )
        .getSingle();
    final n = variaveis.length;
    final rows = await db
        .customSelect(
          'SELECT a.id_aluno, a.nome FROM aluno a $where '
          'ORDER BY a.nome, a.id_aluno LIMIT \$${n + 1} OFFSET \$${n + 2}',
          variables: [
            ...variaveis,
            Variable.withInt(limit),
            Variable.withInt(offset),
          ],
        )
        .get();
    return (
      itens: rows
          .map(
            (r) => AlunoDisponivelDto(
              idAluno: r.read<int>('id_aluno'),
              nome: r.read<String>('nome'),
            ),
          )
          .toList(),
      total: total.read<int>('total'),
    );
  });

  /// Vinculados ao professor sem acesso nos ultimos 30 dias ou que nunca
  /// acessaram; os que nunca acessaram vem primeiro.
  Future<({List<AlunoInativoDto> itens, int total})> inativos(
    int idProfessor, {
    required int limit,
    required int offset,
  }) => db.transaction(() async {
    await db.customStatement('SET TRANSACTION ISOLATION LEVEL REPEATABLE READ');
    const where =
        'FROM vinculo_professor_aluno v JOIN aluno a ON a.id_aluno = v.id_aluno '
        'WHERE v.id_professor = \$1 AND v.status AND (a.data_ultimo_acesso IS NULL '
        "OR a.data_ultimo_acesso < statement_timestamp() - interval '30 days')";
    final total = await db
        .customSelect(
          'SELECT count(*) AS total $where',
          variables: [Variable.withInt(idProfessor)],
        )
        .getSingle();
    final rows = await db
        .customSelect(
          'SELECT a.id_aluno, a.nome, ($_hoje - '
          "(a.data_ultimo_acesso AT TIME ZONE 'America/Sao_Paulo')::date) "
          'AS dias_sem_acesso $where '
          'ORDER BY a.data_ultimo_acesso ASC NULLS FIRST, a.nome, a.id_aluno '
          'LIMIT \$2 OFFSET \$3',
          variables: [
            Variable.withInt(idProfessor),
            Variable.withInt(limit),
            Variable.withInt(offset),
          ],
        )
        .get();
    return (
      itens: rows
          .map(
            (r) => AlunoInativoDto(
              idAluno: r.read<int>('id_aluno'),
              nome: r.read<String>('nome'),
              diasSemAcesso: r.readNullable<int>('dias_sem_acesso'),
            ),
          )
          .toList(),
      total: total.read<int>('total'),
    );
  });

  /// Aluno com vinculo ativo com [idProfessor] e sua medida mais recente;
  /// `null` quando nao ha esse vinculo.
  Future<AlunoVinculadoDto?> alunoVinculado(
    int idProfessor,
    int idAluno,
  ) async {
    final row = await db
        .customSelect(
          'SELECT a.id_aluno, a.nome, a.restricao_medica, a.observacao_saude, '
          "to_char(v.data_inicio, 'YYYY-MM-DD') AS vinculo_desde, "
          "to_char(m.data_avaliacao, 'YYYY-MM-DD') AS ultima_avaliacao, "
          'm.imc::text AS imc, m.peso::text AS peso, m.altura::text AS altura '
          'FROM vinculo_professor_aluno v JOIN aluno a ON a.id_aluno = v.id_aluno '
          'LEFT JOIN LATERAL (SELECT data_avaliacao, peso, altura, imc '
          'FROM avaliacao av WHERE av.id_aluno = a.id_aluno '
          'ORDER BY data_avaliacao DESC, id_avaliacao DESC LIMIT 1) m ON TRUE '
          'WHERE v.id_professor = \$1 AND v.id_aluno = \$2 AND v.status',
          variables: [Variable.withInt(idProfessor), Variable.withInt(idAluno)],
        )
        .getSingleOrNull();
    if (row == null) return null;
    double? numero(String coluna) {
      final texto = row.readNullable<String>(coluna);
      return texto == null ? null : double.parse(texto);
    }

    return AlunoVinculadoDto(
      idAluno: row.read<int>('id_aluno'),
      nome: row.read<String>('nome'),
      restricaoMedica: row.readNullable<String>('restricao_medica'),
      observacaoSaude: row.readNullable<String>('observacao_saude'),
      vinculoDesde: row.read<String>('vinculo_desde'),
      ultimaAvaliacao: row.readNullable<String>('ultima_avaliacao'),
      imc: numero('imc'),
      ultimoPeso: numero('peso'),
      ultimaAltura: numero('altura'),
    );
  }

  /// Nome do professor com vinculo ativo, por aluno. Aluno sem vinculo ativo
  /// fica fora do mapa.
  Future<Map<int, String>> professorAtivoPorAluno(List<int> idsAluno) async {
    if (idsAluno.isEmpty) return const {};
    final marcadores = [for (var i = 1; i <= idsAluno.length; i++) '\$$i']
        .join(', ');
    final rows = await db
        .customSelect(
          'SELECT v.id_aluno, p.nome FROM vinculo_professor_aluno v '
          'JOIN professor p ON p.id_professor = v.id_professor '
          'WHERE v.status AND v.id_aluno IN ($marcadores)',
          variables: [for (final id in idsAluno) Variable.withInt(id)],
        )
        .get();
    return {
      for (final r in rows) r.read<int>('id_aluno'): r.read<String>('nome'),
    };
  }

  VinculoDto _vinculo(QueryRow row) => VinculoDto(
    idVinculo: row.read<int>('id_vinculo'),
    idProfessor: row.read<int>('id_professor'),
    professorNome: row.read<String>('professor_nome'),
    idAluno: row.read<int>('id_aluno'),
    alunoNome: row.read<String>('aluno_nome'),
    dataInicio: row.read<String>('data_inicio'),
    dataFim: row.readNullable<String>('data_fim'),
    status: row.read<bool>('status'),
    ultimaAvaliacao: row.readNullable<String>('ultima_avaliacao'),
  );
}
