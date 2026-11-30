import 'endereco_dto.dart';

/// Aluno na listagem do admin e nas respostas de escrita.
///
/// `status`: `true` ativo, `false` inativo — o admin precisa ver qual dos
/// dois para decidir entre reativar e excluir.
Map<String, dynamic> alunoToPublicJson({
  required int idAluno,
  required String nome,
  required String email,
  required String telefone,
  required bool status,
}) {
  return {
    'id_aluno': idAluno,
    'nome': nome,
    'email': email,
    'telefone': telefone,
    'status': status,
  };
}

/// Cadastro do aluno lido pelo **admin**: dados publicos, CPF, data de
/// nascimento (`AAAA-MM-DD`) e endereco (nulo se nao houver). Sem saude e
/// sem o hash.
Map<String, dynamic> alunoCadastroToJson({
  required int idAluno,
  required String nome,
  required String email,
  required String telefone,
  required bool status,
  required String cpf,
  required String dataNascimento,
  required String dataCadastro,
  required EnderecoDto? endereco,
}) {
  return {
    ...alunoToPublicJson(
      idAluno: idAluno,
      nome: nome,
      email: email,
      telefone: telefone,
      status: status,
    ),
    'cpf': cpf,
    'data_nascimento': dataNascimento,
    'data_cadastro': dataCadastro,
    'endereco': endereco?.toJson(),
  };
}

/// Aluno como o **proprio aluno** o enxerga: dados publicos, CPF, data de
/// nascimento (`AAAA-MM-DD`), campos de saude e endereco (nulo se nao
/// houver). Nunca o hash.
Map<String, dynamic> alunoPerfilToJson({
  required int idAluno,
  required String nome,
  required String email,
  required String telefone,
  required bool status,
  required String cpf,
  required String dataNascimento,
  required String? restricaoMedica,
  required String? observacaoSaude,
  required String dataCadastro,
  required EnderecoDto? endereco,
}) {
  return {
    ...alunoToPublicJson(
      idAluno: idAluno,
      nome: nome,
      email: email,
      telefone: telefone,
      status: status,
    ),
    'cpf': cpf,
    'data_nascimento': dataNascimento,
    'data_cadastro': dataCadastro,
    'restricao_medica': restricaoMedica,
    'observacao_saude': observacaoSaude,
    'endereco': endereco?.toJson(),
  };
}
