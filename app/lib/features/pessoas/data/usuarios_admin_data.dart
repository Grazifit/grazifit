/// Alunos por página na aba Pessoas.
const tamanhoPaginaUsuariosAdmin = 10;

/// Dados de apresentação da tela administrativa de usuários.
///
/// Os dados vêm de `Repositorios.admin`.
class UsuariosAdminData {
  const UsuariosAdminData({
    required this.alunos,
    required this.professores,
    this.total,
  });

  static const vazio = UsuariosAdminData(alunos: [], professores: []);

  final List<UsuarioAdminData> alunos;
  final List<UsuarioAdminData> professores;

  /// Total de alunos do filtro, vindo do servidor. Sem ele, vale o tamanho
  /// da lista recebida.
  final int? total;

  int get totalAlunos => total ?? alunos.length;
}

/// Resumo público de usuário usado pelas linhas e pelo detalhe local.
class UsuarioAdminData {
  const UsuarioAdminData({
    this.id,
    required this.nome,
    required this.ativo,
    this.statusLegivel,
    this.complemento,
  });

  /// `id_aluno` (ou do professor). Sem id, a linha só abre o resumo local.
  final int? id;
  final String nome;
  final bool ativo;
  final String? statusLegivel;
  final String? complemento;

  String get status => statusLegivel ?? (ativo ? 'Ativo' : 'Inativo');
}
