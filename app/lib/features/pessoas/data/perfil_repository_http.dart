import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/datas.dart';
import 'perfil_aluno.dart';
import 'perfil_repository.dart';

/// Implementação real de [PerfilRepository]: `GET`/`PATCH /aluno/<id>` e
/// `POST /auth/logout`.
///
/// O `GET` traz CPF, nascimento (`AAAA-MM-DD`, convertido para `dd/MM/aaaa`)
/// e o endereço atual. O `PATCH` envia só telefone e endereço; o backend
/// recusa os demais campos com 403.
class PerfilRepositoryHttp implements PerfilRepository {
  const PerfilRepositoryHttp(this._api, this._idAluno, this._aoSair);

  final ApiClient _api;
  final int? Function() _idAluno;

  /// Limpa a sessão local (token e usuário).
  final void Function() _aoSair;

  int get _id {
    final id = _idAluno();
    if (id == null) throw const ApiException(statusCode: 401);
    return id;
  }

  @override
  Future<PerfilAluno> buscarPerfil() async {
    final json = await _api.get('/aluno/$_id');
    return PerfilAluno(
      nome: json['nome'] as String,
      desde: Datas.diaMesAno(json['data_cadastro'] as String?) ?? '',
      email: json['email'] as String,
      telefone: json['telefone'] as String,
      cpf: (json['cpf'] as String?) ?? '',
      nascimento: _dataBr(json['data_nascimento'] as String?),
      endereco: json['endereco'] as Map<String, dynamic>?,
      restricaoMedica: json['restricao_medica'] as String?,
      observacoesSaude: json['observacao_saude'] as String?,
    );
  }

  @override
  Future<void> atualizarPerfil({
    required String telefone,
    Map<String, dynamic>? endereco,
    bool removerEndereco = false,
    String? restricaoMedica,
    String? observacaoSaude,
  }) async {
    await _api.patch('/aluno/$_id', {
      'telefone': telefone.trim(),
      if (removerEndereco)
        'endereco': null
      else if (endereco != null)
        'endereco': endereco,
      'restricao_medica': ?restricaoMedica,
      'observacao_saude': ?observacaoSaude,
    });
  }

  @override
  Future<void> atualizarSaude({
    required String restricaoMedica,
    required String observacaoSaude,
  }) async {
    await _api.patch('/aluno/$_id', {
      'restricao_medica': restricaoMedica,
      'observacao_saude': observacaoSaude,
    });
  }

  @override
  Future<void> sair() async {
    try {
      await _api.post('/auth/logout', const {});
    } on ApiException {
      // Token já expirado ou sem rede: a sessão local sai do mesmo jeito.
    }
    _aoSair();
  }

  /// `AAAA-MM-DD` para `dd/MM/aaaa`. Vazio se ausente ou fora do formato.
  static String _dataBr(String? iso) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(iso ?? '');
    if (m == null) return '';
    return '${m[3]}/${m[2]}/${m[1]}';
  }
}
