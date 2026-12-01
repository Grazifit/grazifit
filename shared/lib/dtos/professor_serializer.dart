import 'endereco_dto.dart';

Map<String, dynamic> professorToPublicJson({
  required int idProfessor,
  required String nome,
  required String email,
  required String telefone,
  required bool status,
  required String dataCadastro,
}) {
  return {
    'id_professor': idProfessor,
    'nome': nome,
    'email': email,
    'telefone': telefone,
    'status': status,
    'data_cadastro': dataCadastro,
  };
}

/// Cadastro lido pelo administrador ou pelo próprio professor: dados, CPF e endereco
/// (nulo se nao houver). Nunca o hash.
Map<String, dynamic> professorCadastroToJson({
  required int idProfessor,
  required String nome,
  required String email,
  required String telefone,
  required bool status,
  required String cpf,
  required String dataCadastro,
  required EnderecoDto? endereco,
}) {
  return {
    ...professorToPublicJson(
      idProfessor: idProfessor,
      nome: nome,
      email: email,
      telefone: telefone,
      status: status,
      dataCadastro: dataCadastro,
    ),
    'cpf': cpf,
    'endereco': endereco?.toJson(),
  };
}
