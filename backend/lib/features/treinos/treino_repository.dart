import 'package:drift/drift.dart' show QueryRow, Variable;

import '../../database/database.dart';
import '../../shared/autorizacao/identidade.dart';

typedef AlunoVinculadoAoProfessor = ({
  int id,
  String nome,
  String? ultimaAvaliacao,
});

/// Treino livre (do sistema): `treino.id_admin` preenchido, sem aluno nem
/// professor.
class TreinoLivre {
  const TreinoLivre({
    required this.idTreino,
    required this.nome,
    required this.tipo,
  });

  final int idTreino;
  final String nome;
  final String tipo;
}

/// Execucao de treino registrada em `historico_treino`, com o nome do treino.
class Execucao {
  const Execucao({
    required this.idHistorico,
    required this.idTreino,
    required this.treinoNome,
    required this.dataExecucao,
    required this.status,
  });

  final int idHistorico;
  final int idTreino;
  final String treinoNome;

  /// `AAAA-MM-DD`.
  final String dataExecucao;
  final bool status;
}

/// Uma linha de `treino_exercicio` a gravar. A prescricao tem a forma do tipo
/// do exercicio (`ck_treino_exercicio_prescricao`): musculacao usa [series],
/// [repeticoes] e [carga]; cardio, [duracaoMinutos]; mobilidade, [series] e
/// [duracaoSegundos]. O que nao e do tipo fica `null`.
class NovoTreinoItem {
  const NovoTreinoItem({
    required this.idExercicio,
    required this.ordem,
    this.series,
    this.repeticoes,
    this.carga,
    this.duracaoMinutos,
    this.duracaoSegundos,
  });

  final int idExercicio;
  final int ordem;
  final int? series;
  final int? repeticoes;
  final String? carga;
  final int? duracaoMinutos;
  final int? duracaoSegundos;
}

/// Uma linha de `treino_exercicio` como lida: junta `nome`, `dificuldade` e
/// `tipo` do `exercicio`, que `treino_exercicio` nao guarda.
class TreinoItem extends NovoTreinoItem {
  const TreinoItem({
    required super.idExercicio,
    required super.ordem,
    super.series,
    super.repeticoes,
    super.carga,
    super.duracaoMinutos,
    super.duracaoSegundos,
    required this.nome,
    required this.dificuldade,
    required this.tipo,
  });

  final String nome;
  final String dificuldade;
  final String tipo;
}

/// Treino com os exercicios, na ordem de execucao.
///
/// Origem (`ck_treino_origem`): livre quando [idAdmin] esta preenchido;
/// personalizado quando [idAluno] e [idProfessor] estao.
class Treino {
  const Treino({
    required this.idTreino,
    this.idAdmin,
    this.idAluno,
    this.idProfessor,
    this.alunoNome,
    this.professorNome,
    required this.nome,
    required this.tipo,
    required this.exercicios,
  });

  final int idTreino;
  final int? idAdmin;
  final int? idAluno;
  final int? idProfessor;

  /// Nomes lidos de `aluno` e `professor` (so no treino personalizado).
  final String? alunoNome;
  final String? professorNome;
  final String nome;
  final String tipo;
  final List<TreinoItem> exercicios;

  bool get livre => idAdmin != null;
}

/// Acesso a `treino` e `treino_exercicio`. Nao valida nem decide permissao
/// (isso e do `TreinoService`) e nao traduz erro do banco: a
/// `ServerException` sobe crua para o tradutor unico,
/// `lib/shared/erros/tradutor_erro_banco.dart`.
class TreinoRepository {
  TreinoRepository(this._db);

  final GraziDatabase _db;

  /// `treino` com o nome do aluno e do professor (so o personalizado os tem,
  /// por isso `LEFT JOIN`).
  static const String _selectTreino =
      'SELECT t.id_treino, t.id_admin, t.id_aluno, t.id_professor, '
      't.nome, t.tipo, a.nome AS aluno_nome, p.nome AS professor_nome '
      'FROM treino t '
      'LEFT JOIN aluno a ON a.id_aluno = t.id_aluno '
      'LEFT JOIN professor p ON p.id_professor = t.id_professor';

  Future<T> transacao<T>(Future<T> Function() acao) => _db.transaction(acao);

  Future<List<TreinoLivre>> listarLivres({
    required int limit,
    required int offset,
  }) async {
    final linhas = await _db
        .customSelect(
          '''
      SELECT id_treino, nome, tipo
        FROM treino
       WHERE id_admin IS NOT NULL
       ORDER BY nome, id_treino
       LIMIT \$1 OFFSET \$2
    ''',
          variables: [Variable.withInt(limit), Variable.withInt(offset)],
        )
        .get();
    return linhas
        .map(
          (l) => TreinoLivre(
            idTreino: l.read<int>('id_treino'),
            nome: l.read<String>('nome'),
            tipo: l.read<String>('tipo'),
          ),
        )
        .toList();
  }

  Future<int> contarLivres() async {
    final linha = await _db
        .customSelect(
          'SELECT COUNT(*)::int AS total FROM treino WHERE id_admin IS NOT NULL',
        )
        .getSingle();
    return linha.read<int>('total');
  }

  /// `null` quando o treino nao existe. Com [bloquear], trava a linha ate o
  /// fim da transacao (edicao e exclusao nao se atropelam).
  Future<Treino?> buscarPorId(int idTreino, {bool bloquear = false}) async {
    final linha = await _db
        .customSelect(
          '$_selectTreino WHERE t.id_treino = \$1'
          '${bloquear ? ' FOR UPDATE OF t' : ''}',
          variables: [Variable.withInt(idTreino)],
        )
        .getSingleOrNull();
    if (linha == null) return null;
    final itens = await _carregarItens([idTreino]);
    return _treino(linha, itens[idTreino] ?? const []);
  }

  /// Uma pagina dos treinos que [identidade] pode ler, em ordem alfabetica.
  /// O desempate por `id_treino` mantem a paginacao estavel.
  Future<List<Treino>> listar(
    Identidade identidade, {
    int? idAluno,
    String? origem,
    required int limit,
    required int offset,
  }) async {
    final variaveis = <Variable>[];
    final filtro = _filtro(identidade, idAluno, origem, variaveis);
    variaveis
      ..add(Variable.withInt(limit))
      ..add(Variable.withInt(offset));
    final linhas = await _db
        .customSelect(
          '$_selectTreino WHERE $filtro '
          'ORDER BY t.nome, t.id_treino '
          'LIMIT \$${variaveis.length - 1} OFFSET \$${variaveis.length}',
          variables: variaveis,
        )
        .get();
    final ids = [for (final l in linhas) l.read<int>('id_treino')];
    final itens = await _carregarItens(ids);
    return [
      for (final l in linhas) _treino(l, itens[l.read<int>('id_treino')] ?? []),
    ];
  }

  Future<int> contar(
    Identidade identidade, {
    int? idAluno,
    String? origem,
  }) async {
    final variaveis = <Variable>[];
    final filtro = _filtro(identidade, idAluno, origem, variaveis);
    final linha = await _db
        .customSelect(
          'SELECT COUNT(*)::int AS total FROM treino t WHERE $filtro',
          variables: variaveis,
        )
        .getSingle();
    return linha.read<int>('total');
  }

  /// Escopo de leitura (D16): admin le tudo; professor le os livres e os
  /// personalizados dele cujo aluno ainda tem vinculo ativo; aluno le os
  /// livres e os proprios. Acrescenta em [variaveis] na ordem dos `$n`.
  String _filtro(
    Identidade identidade,
    int? idAluno,
    String? origem,
    List<Variable> variaveis,
  ) {
    final partes = <String>[];
    switch (identidade.papel) {
      case Papel.admin:
        break;
      case Papel.professor:
        variaveis.add(Variable.withInt(identidade.id));
        partes.add(
          '(t.id_admin IS NOT NULL OR (t.id_professor = \$${variaveis.length} '
          'AND EXISTS (SELECT 1 FROM vinculo_professor_aluno v '
          'WHERE v.id_professor = t.id_professor '
          'AND v.id_aluno = t.id_aluno AND v.status)))',
        );
      case Papel.aluno:
        variaveis.add(Variable.withInt(identidade.id));
        partes.add(
          '(t.id_admin IS NOT NULL OR t.id_aluno = \$${variaveis.length})',
        );
    }
    if (idAluno != null) {
      variaveis.add(Variable.withInt(idAluno));
      partes.add('t.id_aluno = \$${variaveis.length}');
    }
    // Origem (`ck_treino_origem`): livre tem `id_admin`; personalizado, nao.
    if (origem == 'livre') partes.add('t.id_admin IS NOT NULL');
    if (origem == 'personalizado') partes.add('t.id_admin IS NULL');
    return partes.isEmpty ? 'TRUE' : partes.join(' AND ');
  }

  Future<List<AlunoVinculadoAoProfessor>> listarAlunosVinculados(
    int idProfessor,
  ) async {
    final linhas = await _db
        .customSelect(
          '''
      SELECT a.id_aluno, a.nome,
             to_char(a.data_avaliacao, 'YYYY-MM-DD') AS ultima_avaliacao
        FROM vinculo_professor_aluno v
        JOIN vw_aluno_medida_atual a ON a.id_aluno = v.id_aluno
       WHERE v.id_professor = \$1 AND v.status = TRUE
       ORDER BY lower(a.nome), a.id_aluno
      ''',
          variables: [Variable<int>(idProfessor)],
        )
        .get();
    return [
      for (final linha in linhas)
        (
          id: linha.read<int>('id_aluno'),
          nome: linha.read<String>('nome'),
          ultimaAvaliacao: linha.readNullable<String>('ultima_avaliacao'),
        ),
    ];
  }

  /// Vinculo `ativo` entre professor e aluno (D16). Nenhuma constraint
  /// garante isso para `treino`; a regra mora no service.
  Future<bool> vinculoAtivo(int idProfessor, int idAluno) async {
    final linha = await _db
        .customSelect(
          'SELECT 1 FROM vinculo_professor_aluno '
          'WHERE id_professor = \$1 AND id_aluno = \$2 AND status LIMIT 1',
          variables: [Variable.withInt(idProfessor), Variable.withInt(idAluno)],
        )
        .getSingleOrNull();
    return linha != null;
  }

  Future<bool> alunoExiste(int idAluno) async =>
      await _db
          .customSelect(
            'SELECT 1 FROM aluno WHERE id_aluno = \$1',
            variables: [Variable.withInt(idAluno)],
          )
          .getSingleOrNull() !=
      null;

  Future<bool> professorExiste(int idProfessor) async =>
      await _db
          .customSelect(
            'SELECT 1 FROM professor WHERE id_professor = \$1',
            variables: [Variable.withInt(idProfessor)],
          )
          .getSingleOrNull() !=
      null;

  /// Dos [ids] pedidos, os que existem em `exercicio`, cada um com o seu tipo.
  Future<Map<int, String>> tiposDosExercicios(Set<int> ids) async {
    if (ids.isEmpty) return {};
    final lista = ids.toList();
    final marcas = [for (var i = 1; i <= lista.length; i++) '\$$i'].join(', ');
    final linhas = await _db
        .customSelect(
          'SELECT id_exercicio, tipo FROM exercicio '
          'WHERE id_exercicio IN ($marcas)',
          variables: [for (final id in lista) Variable.withInt(id)],
        )
        .get();
    return {
      for (final l in linhas) l.read<int>('id_exercicio'): l.read<String>('tipo'),
    };
  }

  /// Insere o treino e seus exercicios. Chame dentro de [transacao].
  Future<Treino> criar({
    int? idAdmin,
    int? idAluno,
    int? idProfessor,
    required String nome,
    required String tipo,
    required List<NovoTreinoItem> exercicios,
  }) async {
    final linha = await _db
        .customSelect(
          'INSERT INTO treino (id_admin, id_aluno, id_professor, nome, tipo) '
          'VALUES (\$1, \$2, \$3, \$4, \$5) RETURNING id_treino',
          variables: [
            Variable<int>(idAdmin),
            Variable<int>(idAluno),
            Variable<int>(idProfessor),
            Variable.withString(nome),
            Variable.withString(tipo),
          ],
        )
        .getSingle();
    final idTreino = linha.read<int>('id_treino');
    await _inserirItens(idTreino, exercicios);
    return (await buscarPorId(idTreino))!;
  }

  /// Altera so o que vier preenchido. [exercicios] nao nulo substitui a
  /// lista inteira. Devolve `null` quando o treino nao existe. Chame dentro
  /// de [transacao].
  Future<Treino?> atualizar(
    int idTreino, {
    String? nome,
    String? tipo,
    int? idAluno,
    int? idProfessor,
    List<NovoTreinoItem>? exercicios,
  }) async {
    // Aluno e professor trocam juntos: `ck_treino_origem` exige o par.
    if (idAluno != null && idProfessor != null) {
      await _db.customStatement(
        'UPDATE treino SET id_aluno = \$1, id_professor = \$2 '
        'WHERE id_treino = \$3',
        [idAluno, idProfessor, idTreino],
      );
    }
    if (nome != null || tipo != null) {
      await _db.customStatement(
        'UPDATE treino SET nome = COALESCE(\$1, nome), '
        'tipo = COALESCE(\$2, tipo) WHERE id_treino = \$3',
        [nome, tipo, idTreino],
      );
    }
    if (exercicios != null) {
      await _db.customStatement(
        'DELETE FROM treino_exercicio WHERE id_treino = \$1',
        [idTreino],
      );
      await _inserirItens(idTreino, exercicios);
    }
    return buscarPorId(idTreino);
  }

  /// Janela do historico do aluno, em dias (hoje e os 29 anteriores).
  static const int janelaHistoricoDias = 30;

  static const String _selectExecucao =
      'SELECT h.id_historico, h.id_treino, t.nome AS treino_nome, '
      "to_char(h.data_execucao, 'YYYY-MM-DD') AS data_execucao, h.status "
      'FROM historico_treino h JOIN treino t ON t.id_treino = h.id_treino';

  /// Registra a execucao de [idTreino] por [idAluno], com a data de hoje e
  /// `status` verdadeiro (os padroes do schema). Nao ha unicidade: confirmar
  /// duas vezes no mesmo dia grava duas linhas.
  Future<Execucao> registrarExecucao(int idTreino, int idAluno) async {
    final linha = await _db
        .customSelect(
          'INSERT INTO historico_treino (id_treino, id_aluno) '
          'VALUES (\$1, \$2) RETURNING id_historico',
          variables: [Variable.withInt(idTreino), Variable.withInt(idAluno)],
        )
        .getSingle();
    final registrada = await _db
        .customSelect(
          '$_selectExecucao WHERE h.id_historico = \$1',
          variables: [Variable.withInt(linha.read<int>('id_historico'))],
        )
        .getSingle();
    return _execucao(registrada);
  }

  /// Execucoes de [idAluno] na janela, da mais recente para a mais antiga.
  /// O desempate por `id_historico` mantem a paginacao estavel.
  Future<List<Execucao>> listarExecucoes(
    int idAluno, {
    required int limit,
    required int offset,
  }) async {
    final linhas = await _db
        .customSelect(
          '$_selectExecucao WHERE h.id_aluno = \$1 '
          'AND h.data_execucao > CURRENT_DATE - $janelaHistoricoDias '
          'ORDER BY h.data_execucao DESC, h.id_historico DESC '
          'LIMIT \$2 OFFSET \$3',
          variables: [
            Variable.withInt(idAluno),
            Variable.withInt(limit),
            Variable.withInt(offset),
          ],
        )
        .get();
    return linhas.map(_execucao).toList();
  }

  Future<int> contarExecucoes(int idAluno) async {
    final linha = await _db
        .customSelect(
          'SELECT COUNT(*)::int AS total FROM historico_treino '
          'WHERE id_aluno = \$1 '
          'AND data_execucao > CURRENT_DATE - $janelaHistoricoDias',
          variables: [Variable.withInt(idAluno)],
        )
        .getSingle();
    return linha.read<int>('total');
  }

  Execucao _execucao(QueryRow l) => Execucao(
    idHistorico: l.read<int>('id_historico'),
    idTreino: l.read<int>('id_treino'),
    treinoNome: l.read<String>('treino_nome'),
    dataExecucao: l.read<String>('data_execucao'),
    status: l.read<bool>('status'),
  );

  /// Exclusao real. Devolve `false` quando o treino nao existe.
  ///
  /// Treino com execucao registrada em `historico_treino` faz o banco
  /// recusar com `23001` (FK `RESTRICT`). A excecao sobe crua para o
  /// tradutor unico. Os `treino_exercicio` saem em cascata.
  Future<bool> excluir(int idTreino) async {
    final afetadas = await _db.customUpdate(
      'DELETE FROM treino WHERE id_treino = \$1',
      variables: [Variable.withInt(idTreino)],
      updates: {},
    );
    return afetadas > 0;
  }

  Future<void> _inserirItens(int idTreino, List<NovoTreinoItem> itens) async {
    for (final item in itens) {
      await _db.customStatement(
        'INSERT INTO treino_exercicio '
        '(id_treino, id_exercicio, ordem, series, repeticoes, carga, '
        'duracao_minutos, duracao_segundos) '
        'VALUES (\$1, \$2, \$3, \$4, \$5, \$6, \$7, \$8)',
        [
          idTreino,
          item.idExercicio,
          item.ordem,
          item.series,
          item.repeticoes,
          item.carga,
          item.duracaoMinutos,
          item.duracaoSegundos,
        ],
      );
    }
  }

  Future<Map<int, List<TreinoItem>>> _carregarItens(List<int> ids) async {
    if (ids.isEmpty) return {};
    final marcas = [for (var i = 1; i <= ids.length; i++) '\$$i'].join(', ');
    final linhas = await _db
        .customSelect(
          'SELECT te.id_treino, te.id_exercicio, te.ordem, te.series, '
          'te.repeticoes, te.carga, te.duracao_minutos, te.duracao_segundos, '
          'e.nome, e.dificuldade, e.tipo '
          'FROM treino_exercicio te '
          'JOIN exercicio e ON e.id_exercicio = te.id_exercicio '
          'WHERE te.id_treino IN ($marcas) '
          'ORDER BY te.id_treino, te.ordem',
          variables: [for (final id in ids) Variable.withInt(id)],
        )
        .get();
    final porTreino = <int, List<TreinoItem>>{};
    for (final l in linhas) {
      porTreino
          .putIfAbsent(l.read<int>('id_treino'), () => [])
          .add(
            TreinoItem(
              idExercicio: l.read<int>('id_exercicio'),
              ordem: l.read<int>('ordem'),
              series: l.readNullable<int>('series'),
              repeticoes: l.readNullable<int>('repeticoes'),
              carga: l.readNullable<String>('carga'),
              duracaoMinutos: l.readNullable<int>('duracao_minutos'),
              duracaoSegundos: l.readNullable<int>('duracao_segundos'),
              nome: l.read<String>('nome'),
              dificuldade: l.read<String>('dificuldade'),
              tipo: l.read<String>('tipo'),
            ),
          );
    }
    return porTreino;
  }

  Treino _treino(QueryRow linha, List<TreinoItem> itens) => Treino(
    idTreino: linha.read<int>('id_treino'),
    idAdmin: linha.readNullable<int>('id_admin'),
    idAluno: linha.readNullable<int>('id_aluno'),
    idProfessor: linha.readNullable<int>('id_professor'),
    alunoNome: linha.readNullable<String>('aluno_nome'),
    professorNome: linha.readNullable<String>('professor_nome'),
    nome: linha.read<String>('nome'),
    tipo: linha.read<String>('tipo'),
    exercicios: itens,
  );
}
