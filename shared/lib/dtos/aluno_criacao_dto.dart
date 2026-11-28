import 'endereco_dto.dart';

/// Corpo de `POST /aluno`. Nao tem campo clinico: saude e preenchida pelo
/// proprio aluno.
class AlunoCriacaoDto {
  const AlunoCriacaoDto({
    required this.cpf,
    required this.senha,
    required this.nome,
    required this.telefone,
    required this.email,
    required this.dataNascimento,
    this.endereco,
  });

  final String cpf;
  final String senha;
  final String nome;
  final String telefone;
  final String email;

  /// `AAAA-MM-DD`.
  final String dataNascimento;
  final EnderecoDto? endereco;

  Map<String, dynamic> toJson() => {
    'cpf': cpf,
    'senha': senha,
    'nome': nome,
    'telefone': telefone,
    'email': email,
    'data_nascimento': dataNascimento,
    EnderecoDto.chave: ?endereco?.toJson(),
  };
}
