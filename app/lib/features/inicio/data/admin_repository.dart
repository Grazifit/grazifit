import 'package:shared/dtos/aula_rotulos.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/datas.dart';
import '../../aulas/data/aula_avulsa_admin_data.dart';
import '../../aulas/data/aulas_admin_data.dart';
import '../../exercicios/state/biblioteca_exercicios_admin_state.dart';
import '../../exercicios/state/exercicio_detalhe_admin_state.dart';
import '../../exercicios/state/novo_exercicio_admin_form_state.dart';
import '../../pessoas/data/usuarios_admin_data.dart';
import '../../treinos/state/treino_livre_detalhe_admin_state.dart';
import '../../treinos/state/treinos_livres_admin_state.dart';
import 'inicio_admin_data.dart';

/// Exercício de um treino livre a ser criado.
typedef ExercicioDoTreinoLivre = ({
  int idExercicio,
  int series,
  int repeticoes,
  String carga,
});

abstract class AdminRepository {
  /// Painel inicial: aulas do dia, ocupação, pessoas inativas.
  Future<InicioAdminData> buscarInicio();

  /// Uma página de alunos da tela Pessoas. [ativo] filtra no servidor;
  /// nulo lista todos.
  Future<UsuariosAdminData> buscarUsuarios({int pagina = 1, bool? ativo});

  /// Idem, para professores.
  Future<UsuariosAdminData> buscarProfessores({int pagina = 1, bool? ativo});

  /// Aulas de um dia, para a aba "Aulas".
  Future<List<AulaListaAdminData>> buscarAulas(DateTime dia);

  /// Treinos livres (do sistema), para a aba "Treinos".
  Future<List<TreinoLivreAdminItem>> buscarTreinosLivres();

  /// Professores ativos, na ordem do servidor, para o formulário de aula.
  Future<List<ProfessorAulaAvulsaOpcao>> buscarProfessoresAtivos();

  /// Cria uma aula avulsa.
  Future<void> criarAula(NovaAulaAvulsaAdmin aula);

  /// Edita uma aula (`PATCH /aulas/<id>`) com os campos do formulário.
  Future<void> atualizarAula(int idAula, NovaAulaAvulsaAdmin aula);

  /// Um treino livre com seus exercícios, para o detalhe do treino.
  Future<TreinoLivreDetalheAdminData> buscarTreinoLivre(int id);

  /// Biblioteca de exercícios, para a lista "Exercícios".
  Future<List<ExercicioBibliotecaAdminItem>> buscarExercicios();

  /// Um exercício, para o detalhe do exercício.
  Future<ExercicioDetalheAdminItem> buscarExercicio(int id);

  /// Cadastra um exercício (`POST /exercicio`). Lança [ApiException] em erro.
  Future<void> criarExercicio(NovoExercicioAdminInput dados);

  /// Cria um treino livre (`POST /treinos`) com os exercícios na ordem da
  /// lista. Lança [ApiException] em erro.
  Future<void> criarTreinoLivre({
    required String nome,
    required String tipo,
    required List<ExercicioDoTreinoLivre> exercicios,
  });
}

/// Implementação real de [AdminRepository].
///
/// - Início: `GET /inicio` (aulas de hoje, ocupação e pessoas inativas).
/// - Aulas: `GET /aulas?data=AAAA-MM-DD`.
/// - Treinos livres: `GET /treinos/livres`.
/// - Aula avulsa: `GET /professor?status=ativo` e `POST /aulas`.
/// - Usuários: alunos por `GET /aluno` e professores por `GET /professor`, uma
///   página de [tamanhoPaginaUsuariosAdmin] por vez, com `status` quando há
///   filtro. O complemento (professor do aluno) depende de vínculos e não vem.
/// - Treinos livres: `GET /treinos/livres`; o detalhe (`/:id`) ainda é pendente.
/// - Exercícios: `GET /exercicio`, `GET /exercicio/:id` e `POST /exercicio`.
/// - Criar treino livre: `POST /treinos`.
/// - Usuários: alunos por `GET /aluno`, uma página de [tamanhoPaginaUsuariosAdmin]
///   por vez, com `status` quando há filtro. Professores ficam vazios: não
///   existe `GET /professor` de listagem. O complemento (professor do aluno)
///   depende de vínculos e também não vem.
class AdminRepositoryHttp implements AdminRepository {
  const AdminRepositoryHttp(this._api);

  final ApiClient _api;

  @override
  Future<InicioAdminData> buscarInicio() async {
    final json = await _api.get('/inicio');
    final aulas = ((json['aulas'] as List<dynamic>?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map((a) {
      final ocupadas = a['vagas_ocupadas'] as int;
      final maximas = a['vagas_maximas'] as int;
      return AulaAdminData(
        horarioInicio: a['hora_inicio'] as String,
        horarioFim: a['hora_fim'] as String,
        modalidade: rotuloCategoriaAula(a['categoria'] as String),
        formato: rotuloTipoAula(a['tipo'] as String),
        professor: a['professor'] as String,
        vagasOcupadas: ocupadas,
        vagasTotais: maximas,
        destaqueVagas: ocupadas >= maximas ? 'Lotada' : null,
      );
    }).toList();

    return InicioAdminData(
      dataLegivel: Datas.porExtenso(json['data'] as String?) ?? '',
      aulasHoje: json['aulas_hoje'] as int,
      ocupacaoPercentual: json['ocupacao_percentual'] as int,
      pessoasInativas: json['pessoas_inativas'] as int,
      aulas: aulas,
    );
  }

  @override
  Future<List<AulaListaAdminData>> buscarAulas(DateTime dia) async {
    final data = '${dia.year.toString().padLeft(4, '0')}-'
        '${dia.month.toString().padLeft(2, '0')}-'
        '${dia.day.toString().padLeft(2, '0')}';
    final json = await _api.get(
      '/aulas',
      query: {'data': data, 'limit': '100', 'offset': '0'},
    );
    final aulas = ((json['itens'] as List<dynamic>?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map((a) => AulaListaAdminData(
              id: a['id_aula'] as int,
              horarioInicio: a['hora_inicio'] as String,
              horarioFim: a['hora_fim'] as String,
              modalidade: rotuloCategoriaAula(a['categoria'] as String),
              formato: rotuloTipoAula(a['tipo'] as String),
              vagasOcupadas: a['vagas_ocupadas'] as int,
              vagasTotais: a['vagas_maxima'] as int,
              cancelada: !(a['status'] as bool),
            ))
        .toList();
    aulas.sort((a, b) => a.horarioInicio.compareTo(b.horarioInicio));
    return aulas;
  }

  @override
  Future<List<TreinoLivreAdminItem>> buscarTreinosLivres() async {
    final json = await _api.get(
      '/treinos/livres',
      query: const {'limit': '100', 'offset': '0'},
    );
    return ((json['itens'] as List<dynamic>?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map((t) => TreinoLivreAdminItem(
              id: t['id_treino'] as int,
              nome: t['nome'] as String,
              tipo: t['tipo'] as String,
            ))
        .toList();
  }

  @override
  Future<List<ProfessorAulaAvulsaOpcao>> buscarProfessoresAtivos() async {
    final json = await _api.get(
      '/professor',
      query: const {'status': 'ativo', 'limit': '100', 'offset': '0'},
    );
    return ((json['itens'] as List<dynamic>?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map((p) => ProfessorAulaAvulsaOpcao(
              id: p['id_professor'] as int,
              nome: p['nome'] as String,
            ))
        .toList();
  }

  @override
  Future<TreinoLivreDetalheAdminData> buscarTreinoLivre(int id) async {
    // TODO(backend): GET /treinos/livres/:id ainda não existe. Resposta
    // esperada: { id_treino, nome, tipo, exercicios: [{ id_exercicio, nome,
    // dificuldade, ordem, series, repeticoes, carga }] } (carga é texto).
    // Quando existir, trocar o throw por _api.get('/treinos/livres/$id') e
    // montar TreinoLivreDetalheAdminData com esses campos.
    throw const ApiException.pendente();
  }

  @override
  Future<List<ExercicioBibliotecaAdminItem>> buscarExercicios() async {
    final json = await _api.get(
      '/exercicio',
      query: const {'limit': '100', 'offset': '0'},
    );
    return ((json['itens'] as List<dynamic>?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map((e) => ExercicioBibliotecaAdminItem(
              id: e['id_exercicio'] as int,
              nome: e['nome'] as String,
              dificuldade: e['dificuldade'] as String,
            ))
        .toList();
  }

  @override
  Future<void> criarAula(NovaAulaAvulsaAdmin aula) async {
    await _api.post('/aulas', _corpoAula(aula));
  }

  @override
  Future<void> atualizarAula(int idAula, NovaAulaAvulsaAdmin aula) async {
    await _api.patch('/aulas/$idAula', _corpoAula(aula));
  }

  /// Todos os campos da aula; o backend só troca o que difere do atual.
  Map<String, Object> _corpoAula(NovaAulaAvulsaAdmin aula) {
    final dia = aula.data;
    return {
      'id_professor': aula.professorId,
      'data': '${dia.year.toString().padLeft(4, '0')}-'
          '${dia.month.toString().padLeft(2, '0')}-'
          '${dia.day.toString().padLeft(2, '0')}',
      'hora_inicio': aula.horaInicio,
      'hora_fim': aula.horaFim,
      'tipo': aula.tipo.codigo,
      'categoria': aula.categoria,
      'vagas_maxima': aula.vagasMaxima,
    };
  }

  @override
  Future<ExercicioDetalheAdminItem> buscarExercicio(int id) async {
    final e = await _api.get('/exercicio/$id');
    return ExercicioDetalheAdminItem(
      id: e['id_exercicio'] as int,
      nome: e['nome'] as String,
      instrucoes: e['instrucoes'] as String,
      descricao: e['descricao'] as String?,
      dificuldade: e['dificuldade'] as String,
    );
  }

  @override
  Future<void> criarExercicio(NovoExercicioAdminInput dados) async {
    await _api.post('/exercicio', {
      'nome': dados.nome,
      'instrucoes': dados.instrucoes,
      if (dados.descricao != null) 'descricao': dados.descricao,
      'dificuldade': dados.dificuldade,
    });
  }

  @override
  Future<void> criarTreinoLivre({
    required String nome,
    required String tipo,
    required List<ExercicioDoTreinoLivre> exercicios,
  }) async {
    await _api.post('/treinos', {
      'nome': nome,
      'tipo': tipo,
      'exercicios': [
        for (final e in exercicios)
          {
            'id_exercicio': e.idExercicio,
            'series': e.series,
            'repeticoes': e.repeticoes,
            'carga': e.carga,
          },
      ],
    });
  }

  @override
  Future<UsuariosAdminData> buscarUsuarios({int pagina = 1, bool? ativo}) async {
    assert(pagina >= 1, 'a primeira página é a 1');
    final json =
        await _api.get('/aluno', query: _consultaPagina(pagina, ativo));
    final alunos = _usuarios(json, 'id_aluno');
    return UsuariosAdminData(
      alunos: alunos,
      professores: const [],
      total: (json['total'] as int?) ?? alunos.length,
    );
  }

  @override
  Future<UsuariosAdminData> buscarProfessores({
    int pagina = 1,
    bool? ativo,
  }) async {
    assert(pagina >= 1, 'a primeira página é a 1');
    final json =
        await _api.get('/professor', query: _consultaPagina(pagina, ativo));
    final professores = _usuarios(json, 'id_professor');
    return UsuariosAdminData(
      alunos: const [],
      professores: professores,
      total: (json['total'] as int?) ?? professores.length,
    );
  }

  Map<String, String> _consultaPagina(int pagina, bool? ativo) => {
        'limit': '$tamanhoPaginaUsuariosAdmin',
        'offset': '${(pagina - 1) * tamanhoPaginaUsuariosAdmin}',
        if (ativo != null) 'status': ativo ? 'ativo' : 'inativo',
      };

  List<UsuarioAdminData> _usuarios(Map<String, dynamic> json, String campoId) {
    return ((json['itens'] as List<dynamic>?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map((u) {
      final ativo = u['status'] as bool;
      return UsuarioAdminData(
        id: u[campoId] as int,
        nome: u['nome'] as String,
        ativo: ativo,
        statusLegivel: ativo ? 'Ativo' : 'Inativo',
        complemento: '',
      );
    }).toList();
  }
}
