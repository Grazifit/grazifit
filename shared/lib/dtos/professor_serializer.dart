import 'endereco_dto.dart';

Map<String, dynamic> professorToPublicJson({
  required int idProfessor,
  required String nome,
  required String email,
  required String telefone,
  required bool status,
}) {
  return {
    'id_professor': idProfessor,
    'nome': nome,
    'email': email,
    'telefone': telefone,
    'status': status,
  };
}

/// Cadastro do professor lido pelo **admin**: dados publicos, CPF e endereco
/// (nulo se nao houver). Nunca o hash.
Map<String, dynamic> professorCadastroToJson({
  required int idProfessor,
  required String nome,
  required String email,
  required String telefone,
  required bool status,
  required String cpf,
  required EnderecoDto? endereco,
}) {
  return {
    ...professorToPublicJson(
      idProfessor: idProfessor,
      nome: nome,
      email: email,
      telefone: telefone,
      status: status,
    ),
    'cpf': cpf,
    'endereco': endereco?.toJson(),
  };
}
