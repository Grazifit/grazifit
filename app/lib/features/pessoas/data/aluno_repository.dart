import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/dtos/aluno_criacao_dto.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'aluno_cadastro.dart';

final alunoRepositoryProvider = Provider<AlunoRepository>(
  (ref) => AlunoRepository(ref.watch(apiClientProvider)),
);

class AlunoRepository {
  const AlunoRepository(this._api);

  final ApiClient _api;

  /// `POST /aluno`. Devolve o `id_aluno` criado.
  Future<int> criar(AlunoCriacaoDto aluno) async {
    final json = await _api.post('/aluno', aluno.toJson());
    final id = json['id_aluno'];
    if (id is! int) throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
    return id;
  }

  /// `GET /aluno/<id>` do admin: dados, CPF, nascimento e endereço.
  Future<AlunoCadastro> buscar(int idAluno) async =>
      AlunoCadastro.fromJson(await _api.get('/aluno/$idAluno'));

  /// `PATCH /aluno/<id>` do admin. Sem [endereco], a chave não vai no corpo
  /// e o endereço salvo não muda. Com [removerEndereco], manda
  /// `endereco: null`. Nunca envia senha.
  Future<void> atualizar(
    int idAluno, {
    required String nome,
    required String cpf,
    required String email,
    required String telefone,
    required String dataNascimento,
    Map<String, dynamic>? endereco,
    bool removerEndereco = false,
  }) async {
    await _api.patch('/aluno/$idAluno', {
      'nome': nome,
      'cpf': cpf,
      'email': email,
      'telefone': telefone,
      'data_nascimento': dataNascimento,
      if (removerEndereco)
        'endereco': null
      else if (endereco != null)
        'endereco': endereco,
    });
  }

  /// `PATCH /aluno/<id>/status`.
  Future<void> alterarStatus(int idAluno, {required bool ativo}) async {
    await _api.patch('/aluno/$idAluno/status', {'status': ativo});
  }

  /// `DELETE /aluno/<id>`. Com histórico, sobe `REGISTRO_EM_USO`.
  Future<void> excluir(int idAluno) async {
    await _api.delete('/aluno/$idAluno');
  }

  /// `PATCH /aluno/<id>/senha`, corpo só com `senha`.
  Future<void> redefinirSenha(int idAluno, String senha) async {
    await _api.patch('/aluno/$idAluno/senha', {'senha': senha});
  }
}
