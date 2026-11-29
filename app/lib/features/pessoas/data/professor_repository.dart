import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/datas.dart';

/// Professor como o backend o devolve (`professorToPublicJson`).
class Professor {
  const Professor({
    required this.idProfessor,
    required this.nome,
    required this.email,
    required this.telefone,
    required this.status,
    this.cpf,
    this.endereco,
    this.desde,
  });

  factory Professor.fromJson(Map<String, dynamic> json) => Professor(
        idProfessor: json['id_professor'] as int,
        nome: json['nome'] as String,
        email: json['email'] as String,
        telefone: json['telefone'] as String,
        status: json['status'] as bool,
        // Só o GET do admin traz cpf e endereço; o PATCH devolve sem eles.
        cpf: json['cpf'] as String?,
        endereco: json['endereco'] as Map<String, dynamic>?,
        desde: Datas.diaMesAno(json['data_cadastro'] as String?),
      );

  final int idProfessor;
  final String nome;
  final String email;
  final String telefone;
  final bool status;
  final String? cpf;

  /// Colunas de `endereco`, ou `null` sem endereço.
  final Map<String, dynamic>? endereco;

  /// `dd/MM/aaaa`, para "Professora desde".
  final String? desde;
}

final professorRepositoryProvider = Provider<ProfessorRepository>(
  (ref) => ProfessorRepository(ref.watch(apiClientProvider)),
);

class ProfessorRepository {
  const ProfessorRepository(this._api);

  final ApiClient _api;

  Future<Professor> criar({
    required String nome,
    required String cpf,
    required String email,
    required String senha,
    required String telefone,
    Map<String, dynamic>? endereco,
  }) async {
    final json = await _api.post('/professor', {
      'nome': nome.trim(),
      'cpf': cpf,
      'email': email.trim(),
      'senha': senha,
      'telefone': telefone,
      // TODO(backend): POST /professor ainda não lê `endereco` (só aluno aceita
      // id_endereco). Colunas iguais às da tabela endereco. Ver
      // docs/integracao-frontend.md, lacuna I-2.
      if (endereco != null) 'endereco': endereco,
    });
    return Professor.fromJson(json);
  }

  /// `GET /professor/<id>` do admin: dados, CPF e endereço.
  Future<Professor> buscar(int idProfessor) async {
    final json = await _api.get('/professor/$idProfessor');
    try {
      return Professor.fromJson(json);
    } on TypeError {
      throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
    }
  }

  /// `PATCH /professor/<id>`; e-mail e endereço só vão se informados.
  Future<Professor> atualizar(
    int idProfessor, {
    required String nome,
    required String telefone,
    String? email,
    Map<String, dynamic>? endereco,
  }) async =>
      Professor.fromJson(await _api.patch('/professor/$idProfessor', {
        'nome': nome.trim(),
        'telefone': telefone,
        'email': ?email?.trim(),
        'endereco': ?endereco,
      }));

  /// `PATCH /professor/<id>` com `status`; inativo sai do seletor de aula avulsa.
  Future<void> alterarStatus(int idProfessor, {required bool ativo}) async {
    await _api.patch('/professor/$idProfessor', {'status': ativo});
  }

  /// `PATCH /professor/<id>/senha`, corpo só com `senha`.
  Future<void> redefinirSenha(int idProfessor, String senha) async {
    await _api.patch('/professor/$idProfessor/senha', {'senha': senha});
  }

  /// `DELETE /professor/<id>`; com vínculo ou histórico, sobe `REGISTRO_EM_USO`.
  Future<void> excluir(int idProfessor) async {
    await _api.delete('/professor/$idProfessor');
  }
}
