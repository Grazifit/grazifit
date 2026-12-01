/// Treino como a API o expoe.
///
/// Recebe valores soltos pelo mesmo motivo de `exercicio_serializer.dart`:
/// esta pasta nao importa nada do projeto.
///
/// Origem (`ck_treino_origem`): `id_admin` preenchido e treino livre;
/// `id_aluno` + `id_professor` preenchidos e treino personalizado.
Map<String, dynamic> treinoToPublicJson({
  required int idTreino,
  int? idAdmin,
  int? idAluno,
  int? idProfessor,
  String? alunoNome,
  String? professorNome,
  required String nome,
  required String tipo,
  required List<Map<String, dynamic>> exercicios,
}) {
  return {
    'id_treino': idTreino,
    'id_admin': idAdmin,
    'id_aluno': idAluno,
    'id_professor': idProfessor,
    'aluno_nome': alunoNome,
    'professor_nome': professorNome,
    'nome': nome,
    'tipo': tipo,
    'exercicios': exercicios,
  };
}

/// Execucao de treino (`historico_treino`) como a API a expoe. `data_execucao`
/// e `AAAA-MM-DD`; `status` verdadeiro e execucao concluida.
Map<String, dynamic> execucaoTreinoToPublicJson({
  required int idHistorico,
  required int idTreino,
  required String treinoNome,
  required String dataExecucao,
  required bool status,
}) {
  return {
    'id_historico': idHistorico,
    'id_treino': idTreino,
    'treino_nome': treinoNome,
    'data_execucao': dataExecucao,
    'status': status,
  };
}

/// Uma linha de `treino_exercicio`, na ordem de execucao. `nome`,
/// `dificuldade` e `tipo` vem do `exercicio` e so aparecem na leitura.
///
/// A prescricao tem a forma do `tipo`: musculacao (`series`, `repeticoes`,
/// `carga`), cardio (`duracao_minutos`) ou mobilidade (`series`,
/// `duracao_segundos`). O que nao e do tipo vai `null`.
Map<String, dynamic> treinoExercicioToPublicJson({
  required int idExercicio,
  required String nome,
  required String dificuldade,
  required String tipo,
  required int ordem,
  int? series,
  int? repeticoes,
  String? carga,
  int? duracaoMinutos,
  int? duracaoSegundos,
}) {
  return {
    'id_exercicio': idExercicio,
    'nome': nome,
    'dificuldade': dificuldade,
    'tipo': tipo,
    'ordem': ordem,
    'series': series,
    'repeticoes': repeticoes,
    'carga': carga,
    'duracao_minutos': duracaoMinutos,
    'duracao_segundos': duracaoSegundos,
  };
}
