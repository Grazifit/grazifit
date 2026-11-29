import 'endereco_dto.dart';

/// Aluno como o **admin** o enxerga.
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

/// Aluno como o **proprio aluno** o enxerga: alem do que o admin ve, o CPF,
/// a data de nascimento (`AAAA-MM-DD`), os campos de saude e o endereco
/// (nulo se nao houver). Nunca o hash.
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
    'restricao_medica': restricaoMedica,
    'observacao_saude': observacaoSaude,
    'endereco': endereco?.toJson(),
  };
}
