import 'package:shared/erros/codigo_erro.dart';

import '../../shared/autorizacao/identidade.dart';
import '../../shared/erros/treino_exception.dart';
import 'treino_repository.dart';

/// Um exercicio como o cliente o envia. A `ordem` nao vem do cliente: e a
/// posicao na lista (1, 2, 3...), atribuida pelo service. Quais campos da
/// prescricao valem depende do tipo do exercicio (ver [TreinoService]).
class EntradaExercicio {
  const EntradaExercicio({
    required this.idExercicio,
    this.series,
    this.repeticoes,
    this.carga,
    this.duracaoMinutos,
    this.duracaoSegundos,
  });

  final int idExercicio;
  final int? series;
  final int? repeticoes;
  final String? carga;
  final int? duracaoMinutos;
  final int? duracaoSegundos;
}

class TreinoService {
  TreinoService(this._repository);

  final TreinoRepository _repository;

  /// Espelha `ck_treino_tipo`.
  static const List<String> tipos = [
    'forca',
    'hipertrofia',
    'resistencia',
    'cardio',
    'mobilidade',
  ];

  /// Treinos livres sao disponiveis a todos os perfis autenticados.
  Future<({List<TreinoLivre> itens, int total})> listarLivres(
    Identidade identidade, {
    required int limit,
    required int offset,
  }) async {
    final itens = await _repository.listarLivres(limit: limit, offset: offset);
    final total = await _repository.contarLivres();
    return (itens: itens, total: total);
  }

  /// Quem cria (D16 e `ck_treino_origem`):
  /// - admin sem `id_aluno`/`id_professor` -> treino livre;
  /// - admin com os dois -> personalizado, se houver vinculo ativo entre eles;
  /// - professor -> sempre personalizado, dele, para aluno com vinculo ativo;
  /// - aluno nunca cria.
  Future<Treino> criar({
    required Identidade identidade,
    required String nome,
    required String tipo,
    int? idAluno,
    int? idProfessor,
    required List<EntradaExercicio> exercicios,
  }) async {
    if (identidade.papel == Papel.aluno) throw const AcessoNegado();

    int? idAdminDono;
    int? alunoDono;
    int? professorDono;

    if (identidade.papel == Papel.professor) {
      if (idProfessor != null && idProfessor != identidade.id) {
        throw const AcessoNegado();
      }
      if (idAluno == null) {
        throw const TreinoValidationException(
          CodigoErro.campoObrigatorio,
          campo: 'id_aluno',
        );
      }
      alunoDono = idAluno;
      professorDono = identidade.id;
    } else if (idAluno == null && idProfessor == null) {
      idAdminDono = identidade.id;
    } else {
      // `ck_treino_origem`: personalizado exige o par completo.
      if (idAluno == null) {
        throw const TreinoValidationException(
          CodigoErro.campoObrigatorio,
          campo: 'id_aluno',
        );
      }
      if (idProfessor == null) {
        throw const TreinoValidationException(
          CodigoErro.campoObrigatorio,
          campo: 'id_professor',
        );
      }
      alunoDono = idAluno;
      professorDono = idProfessor;
    }

    return _repository.transacao(() async {
      if (alunoDono != null && professorDono != null) {
        if (identidade.papel == Papel.professor) {
          // D16: o professor so age sobre aluno com vinculo ativo.
          if (!await _repository.vinculoAtivo(professorDono, alunoDono)) {
            throw const AcessoNegado();
          }
        } else {
          // Admin liga qualquer aluno e professor (decisao do time: o Admin
          // ainda nao controla vinculos). So precisam existir.
          await _exigirPessoas(alunoDono, professorDono);
        }
      }
      final itens = await _itens(exercicios);
      return _repository.criar(
        idAdmin: idAdminDono,
        idAluno: alunoDono,
        idProfessor: professorDono,
        nome: nome.trim(),
        tipo: tipo,
        exercicios: itens,
      );
    });
  }

  Future<Treino> buscarPorId(
    int idTreino, {
    required Identidade identidade,
  }) async {
    final treino = await _repository.buscarPorId(idTreino);
    if (treino == null) throw const TreinoNotFoundException();
    await _exigirLeitura(identidade, treino);
    return treino;
  }

  /// Treino **livre** por id, para o detalhe do Admin e dos demais perfis.
  /// Treino personalizado nao e achado por esta rota: 404, qualquer perfil.
  Future<Treino> buscarLivrePorId(
    int idTreino, {
    required Identidade identidade,
  }) async {
    final treino = await _repository.buscarPorId(idTreino);
    if (treino == null || !treino.livre) throw const TreinoNotFoundException();
    return treino;
  }

  Future<({List<Treino> itens, int total})> listar({
    required Identidade identidade,
    int? idAluno,
    String? origem,
    required int limit,
    required int offset,
  }) async {
    final itens = await _repository.listar(
      identidade,
      idAluno: idAluno,
      origem: origem,
      limit: limit,
      offset: offset,
    );
    final total = await _repository.contar(
      identidade,
      idAluno: idAluno,
      origem: origem,
    );
    return (itens: itens, total: total);
  }

  /// Altera so o que vier. [exercicios] nao nulo substitui a lista inteira.
  ///
  /// Livre e personalizado nao se convertem um no outro. So o **admin** troca o
  /// aluno e o professor de um personalizado, e os dois vao juntos
  /// (`ck_treino_origem` exige o par).
  Future<Treino> atualizar(
    int idTreino, {
    required Identidade identidade,
    String? nome,
    String? tipo,
    int? idAluno,
    int? idProfessor,
    List<EntradaExercicio>? exercicios,
  }) async {
    if (identidade.papel == Papel.aluno) throw const AcessoNegado();
    final trocaPessoas = idAluno != null || idProfessor != null;
    if (trocaPessoas && identidade.papel != Papel.admin) {
      throw const AcessoNegado();
    }
    if (trocaPessoas) {
      if (idAluno == null) {
        throw const TreinoValidationException(
          CodigoErro.campoObrigatorio,
          campo: 'id_aluno',
        );
      }
      if (idProfessor == null) {
        throw const TreinoValidationException(
          CodigoErro.campoObrigatorio,
          campo: 'id_professor',
        );
      }
    }

    return _repository.transacao(() async {
      final atual = await _repository.buscarPorId(idTreino, bloquear: true);
      if (atual == null) throw const TreinoNotFoundException();
      await _exigirEscrita(identidade, atual);

      if (trocaPessoas) {
        // Treino livre nao tem aluno nem professor.
        if (atual.livre) {
          throw const TreinoValidationException(
            CodigoErro.campoInvalido,
            campo: 'id_aluno',
          );
        }
        await _exigirPessoas(idAluno!, idProfessor!);
      }

      final itens = exercicios == null ? null : await _itens(exercicios);
      final treino = await _repository.atualizar(
        idTreino,
        nome: nome?.trim(),
        tipo: tipo,
        idAluno: idAluno,
        idProfessor: idProfessor,
        exercicios: itens,
      );
      return treino!;
    });
  }

  /// Exclusao real. Treino com execucao em `historico_treino`: o banco
  /// recusa e o tradutor devolve `REGISTRO_EM_USO`.
  Future<void> excluir(int idTreino, {required Identidade identidade}) async {
    if (identidade.papel == Papel.aluno) throw const AcessoNegado();

    await _repository.transacao(() async {
      final atual = await _repository.buscarPorId(idTreino, bloquear: true);
      if (atual == null) throw const TreinoNotFoundException();
      await _exigirEscrita(identidade, atual);
      await _repository.excluir(idTreino);
    });
  }

  /// O aluno confirma que executou um treino que ele pode ler (livre ou dele).
  /// Grava em `historico_treino` com a data de hoje. Confirmar de novo no mesmo
  /// dia registra outra execucao. So aluno: professor e admin nao confirmam
  /// por ele (a tabela nao guarda quem confirmou).
  Future<Execucao> registrarExecucao(
    int idTreino, {
    required Identidade identidade,
  }) async {
    if (identidade.papel != Papel.aluno) throw const AcessoNegado();
    final treino = await _repository.buscarPorId(idTreino);
    if (treino == null) throw const TreinoNotFoundException();
    await _exigirLeitura(identidade, treino);
    return _repository.registrarExecucao(idTreino, identidade.id);
  }

  /// O aluno ve o proprio historico. O professor le historico de aluno
  /// vinculado, dentro do mesmo escopo de leitura dos treinos.
  Future<({List<Execucao> itens, int total})> historico(
    Identidade identidade, {
    int? idAluno,
    required int limit,
    required int offset,
  }) async {
    final professor = identidade.papel == Papel.professor;
    final aluno = idAluno ?? identidade.id;
    if (professor) {
      if (idAluno == null ||
          !await _repository.vinculoAtivo(identidade.id, aluno)) {
        throw const AcessoNegado();
      }
    } else if (identidade.papel != Papel.aluno || aluno != identidade.id) {
      throw const AcessoNegado();
    }

    final idProfessor = professor ? identidade.id : null;
    final itens = await _repository.listarExecucoes(
      aluno,
      idProfessor: idProfessor,
      limit: limit,
      offset: offset,
    );
    final total = await _repository.contarExecucoes(
      aluno,
      idProfessor: idProfessor,
    );
    return (itens: itens, total: total);
  }

  // --- Permissao (D16) ---

  /// Admin le tudo; os demais leem os livres. Professor le os personalizados
  /// dele com vinculo ativo; aluno, os proprios.
  Future<void> _exigirLeitura(Identidade identidade, Treino treino) async {
    if (identidade.papel == Papel.admin || treino.livre) return;
    if (identidade.papel == Papel.aluno) {
      if (treino.idAluno == identidade.id) return;
      throw const AcessoNegado();
    }
    await _exigirProfessorDoTreino(identidade, treino);
  }

  /// Admin escreve em tudo. Professor, so nos personalizados dele com
  /// vinculo ativo; livre e so do admin.
  Future<void> _exigirEscrita(Identidade identidade, Treino treino) async {
    if (identidade.papel == Papel.admin) return;
    if (treino.livre) throw const AcessoNegado();
    await _exigirProfessorDoTreino(identidade, treino);
  }

  Future<void> _exigirProfessorDoTreino(
    Identidade identidade,
    Treino treino,
  ) async {
    if (treino.idProfessor != identidade.id ||
        !await _repository.vinculoAtivo(identidade.id, treino.idAluno!)) {
      throw const AcessoNegado();
    }
  }

  /// O aluno e o professor informados precisam existir.
  Future<void> _exigirPessoas(int idAluno, int idProfessor) async {
    if (!await _repository.alunoExiste(idAluno)) {
      throw const TreinoValidationException(
        CodigoErro.campoInvalido,
        campo: 'id_aluno',
      );
    }
    if (!await _repository.professorExiste(idProfessor)) {
      throw const TreinoValidationException(
        CodigoErro.campoInvalido,
        campo: 'id_professor',
      );
    }
  }

  // --- Exercicios ---

  /// Campos da prescricao que cada tipo de exercicio pede; os demais nao
  /// podem vir. Espelha `ck_treino_exercicio_prescricao`.
  static const Map<String, List<String>> _camposPorTipo = {
    'musculacao': ['series', 'repeticoes', 'carga'],
    'cardio': ['duracao_minutos'],
    'mobilidade': ['series', 'duracao_segundos'],
  };

  static const List<String> _todosOsCampos = [
    'series',
    'repeticoes',
    'carga',
    'duracao_minutos',
    'duracao_segundos',
  ];

  /// Confere que todo `id_exercicio` existe, que a prescricao tem a forma do
  /// tipo dele, e numera por posicao. O erro aponta o primeiro item culpado:
  /// `exercicios[2].id_exercicio` ou `exercicios[2].carga`.
  Future<List<NovoTreinoItem>> _itens(List<EntradaExercicio> entradas) async {
    final tipos = await _repository.tiposDosExercicios({
      for (final e in entradas) e.idExercicio,
    });
    for (var i = 0; i < entradas.length; i++) {
      final tipo = tipos[entradas[i].idExercicio];
      if (tipo == null) {
        throw TreinoValidationException(
          CodigoErro.campoInvalido,
          campo: 'exercicios[$i].id_exercicio',
        );
      }
      _exigirPrescricao(i, tipo, entradas[i]);
    }
    return [
      for (var i = 0; i < entradas.length; i++)
        NovoTreinoItem(
          idExercicio: entradas[i].idExercicio,
          ordem: i + 1,
          series: entradas[i].series,
          repeticoes: entradas[i].repeticoes,
          carga: entradas[i].carga,
          duracaoMinutos: entradas[i].duracaoMinutos,
          duracaoSegundos: entradas[i].duracaoSegundos,
        ),
    ];
  }

  /// Os campos do tipo sao obrigatorios; os outros, recusados.
  void _exigirPrescricao(int i, String tipo, EntradaExercicio e) {
    final valores = <String, Object?>{
      'series': e.series,
      'repeticoes': e.repeticoes,
      'carga': e.carga,
      'duracao_minutos': e.duracaoMinutos,
      'duracao_segundos': e.duracaoSegundos,
    };
    final pedidos = _camposPorTipo[tipo] ?? const <String>[];
    for (final campo in _todosOsCampos) {
      final presente = valores[campo] != null;
      if (pedidos.contains(campo) && !presente) {
        throw TreinoValidationException(
          CodigoErro.campoObrigatorio,
          campo: 'exercicios[$i].$campo',
        );
      }
      if (!pedidos.contains(campo) && presente) {
        throw TreinoValidationException(
          CodigoErro.campoInvalido,
          campo: 'exercicios[$i].$campo',
        );
      }
    }
  }
}
