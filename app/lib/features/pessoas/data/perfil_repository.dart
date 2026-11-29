import 'perfil_aluno.dart';

/// Contrato de acesso aos dados do perfil do aluno. As telas só conhecem esta
/// interface.
///
/// Para integrar com o backend, crie uma classe que a implemente (ex.:
/// `PerfilRepositoryHttp`), usando `PerfilAluno.fromJson`, e troque a linha de
/// perfil em `core/data/repositorios.dart`.
abstract class PerfilRepository {
  /// Perfil do aluno logado.
  Future<PerfilAluno> buscarPerfil();

  /// Atualiza os dados que o aluno pode editar: telefone e, se informados,
  /// [endereco] (corpo no formato da tabela `endereco`), [restricaoMedica] e
  /// [observacaoSaude]. Campo de saúde vazio limpa o valor salvo. Nome,
  /// e-mail, CPF, nascimento e senha não são enviados. Deve lançar uma
  /// exceção se não for possível salvar. [removerEndereco] manda
  /// `endereco: null` e apaga o endereço salvo.
  Future<void> atualizarPerfil({
    required String telefone,
    Map<String, dynamic>? endereco,
    bool removerEndereco = false,
    String? restricaoMedica,
    String? observacaoSaude,
  });

  /// Grava a saúde informada pelo próprio aluno (`restricao_medica` e
  /// `observacao_saude`). Campo vazio é válido e limpa o valor salvo.
  Future<void> atualizarSaude({
    required String restricaoMedica,
    required String observacaoSaude,
  });

  /// Encerra a sessão do aluno (ex.: invalida o token e limpa os dados salvos
  /// no aparelho). Deve lançar uma exceção se não for possível sair.
  Future<void> sair();
}
