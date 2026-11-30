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

/// Uma linha de `treino_exercicio`, na ordem de execucao. `nome` e
/// `dificuldade` vem do `exercicio` e so aparecem na leitura.
Map<String, dynamic> treinoExercicioToPublicJson({
  required int idExercicio,
  required String nome,
  required String dificuldade,
  required int ordem,
  required int series,
  required int repeticoes,
  required String carga,
}) {
  return {
    'id_exercicio': idExercicio,
    'nome': nome,
    'dificuldade': dificuldade,
    'ordem': ordem,
    'series': series,
    'repeticoes': repeticoes,
    'carga': carga,
  };
}
