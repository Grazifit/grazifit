/// Vinculo professor-aluno como a API o expoe. Datas em `AAAA-MM-DD`;
/// `status` `true` = ativo.
class VinculoDto {
  const VinculoDto({
    required this.idVinculo,
    required this.idProfessor,
    required this.professorNome,
    required this.idAluno,
    required this.alunoNome,
    required this.dataInicio,
    required this.dataFim,
    required this.status,
    required this.ultimaAvaliacao,
  });

  final int idVinculo;
  final int idProfessor;
  final String professorNome;
  final int idAluno;
  final String alunoNome;
  final String dataInicio;
  final String? dataFim;
  final bool status;

  /// Data da avaliacao mais recente do aluno, com qualquer professor.
  final String? ultimaAvaliacao;

  factory VinculoDto.fromJson(Map<String, dynamic> json) => VinculoDto(
    idVinculo: json['id_vinculo'] as int,
    idProfessor: json['id_professor'] as int,
    professorNome: json['professor_nome'] as String,
    idAluno: json['id_aluno'] as int,
    alunoNome: json['aluno_nome'] as String,
    dataInicio: json['data_inicio'] as String,
    dataFim: json['data_fim'] as String?,
    status: json['status'] as bool,
    ultimaAvaliacao: json['ultima_avaliacao'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id_vinculo': idVinculo,
    'id_professor': idProfessor,
    'professor_nome': professorNome,
    'id_aluno': idAluno,
    'aluno_nome': alunoNome,
    'data_inicio': dataInicio,
    'data_fim': dataFim,
    'status': status,
    'ultima_avaliacao': ultimaAvaliacao,
  };
}

/// Aluno ativo sem vinculo ativo, oferecido para vincular.
class AlunoDisponivelDto {
  const AlunoDisponivelDto({required this.idAluno, required this.nome});

  final int idAluno;
  final String nome;

  factory AlunoDisponivelDto.fromJson(Map<String, dynamic> json) =>
      AlunoDisponivelDto(
        idAluno: json['id_aluno'] as int,
        nome: json['nome'] as String,
      );

  Map<String, dynamic> toJson() => {'id_aluno': idAluno, 'nome': nome};
}

/// Aluno vinculado sem acesso recente. `diasSemAcesso` nulo = nunca acessou.
class AlunoInativoDto {
  const AlunoInativoDto({
    required this.idAluno,
    required this.nome,
    required this.diasSemAcesso,
  });

  final int idAluno;
  final String nome;
  final int? diasSemAcesso;

  factory AlunoInativoDto.fromJson(Map<String, dynamic> json) =>
      AlunoInativoDto(
        idAluno: json['id_aluno'] as int,
        nome: json['nome'] as String,
        diasSemAcesso: json['dias_sem_acesso'] as int?,
      );

  Map<String, dynamic> toJson() => {
    'id_aluno': idAluno,
    'nome': nome,
    'dias_sem_acesso': diasSemAcesso,
  };
}

/// Aluno na visao do professor vinculado: dados gerais, saude so leitura e
/// a medida mais recente. Sem contadores de treino.
class AlunoVinculadoDto {
  const AlunoVinculadoDto({
    required this.idAluno,
    required this.nome,
    required this.restricaoMedica,
    required this.observacaoSaude,
    required this.vinculoDesde,
    required this.ultimaAvaliacao,
    required this.imc,
    required this.ultimoPeso,
    required this.ultimaAltura,
  });

  final int idAluno;
  final String nome;
  final String? restricaoMedica;
  final String? observacaoSaude;
  final String vinculoDesde;
  final String? ultimaAvaliacao;
  final double? imc;
  final double? ultimoPeso;
  final double? ultimaAltura;

  factory AlunoVinculadoDto.fromJson(Map<String, dynamic> json) =>
      AlunoVinculadoDto(
        idAluno: json['id_aluno'] as int,
        nome: json['nome'] as String,
        restricaoMedica: json['restricao_medica'] as String?,
        observacaoSaude: json['observacao_saude'] as String?,
        vinculoDesde: json['vinculo_desde'] as String,
        ultimaAvaliacao: json['ultima_avaliacao'] as String?,
        imc: (json['imc'] as num?)?.toDouble(),
        ultimoPeso: (json['ultimo_peso'] as num?)?.toDouble(),
        ultimaAltura: (json['ultima_altura'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
    'id_aluno': idAluno,
    'nome': nome,
    'restricao_medica': restricaoMedica,
    'observacao_saude': observacaoSaude,
    'vinculo_desde': vinculoDesde,
    'ultima_avaliacao': ultimaAvaliacao,
    'imc': imc,
    'ultimo_peso': ultimoPeso,
    'ultima_altura': ultimaAltura,
  };
}
