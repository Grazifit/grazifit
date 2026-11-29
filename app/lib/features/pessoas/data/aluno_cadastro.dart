import '../../../core/network/api_exception.dart';

/// Cadastro do aluno lido pelo admin (`GET /aluno/<id>`). Sem saúde.
class AlunoCadastro {
  const AlunoCadastro({
    required this.id,
    required this.nome,
    required this.email,
    required this.telefone,
    required this.ativo,
    required this.cpf,
    required this.dataNascimento,
    this.endereco,
  });

  final int id;
  final String nome;
  final String email;
  final String telefone;
  final bool ativo;

  /// Só dígitos, como o backend grava.
  final String cpf;

  /// `AAAA-MM-DD`.
  final String dataNascimento;

  /// Colunas de `endereco`, ou `null` sem endereço.
  final Map<String, dynamic>? endereco;

  /// Campo ausente ou de tipo errado vira `RESPOSTA_INVALIDA`.
  factory AlunoCadastro.fromJson(Map<String, dynamic> json) {
    try {
      return AlunoCadastro(
        id: json['id_aluno'] as int,
        nome: json['nome'] as String,
        email: json['email'] as String,
        telefone: json['telefone'] as String,
        ativo: json['status'] as bool,
        cpf: json['cpf'] as String,
        dataNascimento: json['data_nascimento'] as String,
        endereco: json['endereco'] as Map<String, dynamic>?,
      );
    } on TypeError {
      throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
    }
  }
}
