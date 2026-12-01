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
import '../../treinos/state/treinos_personalizados_admin_state.dart';
import '../../treinos/state/treinos_livres_admin_state.dart';
import 'inicio_admin_data.dart';

/// Exercício de um treino livre a ser criado.
///
/// A prescrição tem a forma do tipo do exercício: musculação usa [series],
/// [repeticoes] e [carga]; cardio, [duracaoMinutos]; mobilidade, [series] e
/// [duracaoSegundos]. O que não é do tipo vai nulo e não é enviado.
typedef ExercicioDoTreinoLivre = ({
  int idExercicio,
  int? series,
  int? repeticoes,
  String? carga,
  int? duracaoMinutos,
  int? duracaoSegundos,
});

Map<String, Object> exercicioDoTreinoJson(ExercicioDoTreinoLivre e) => {
      'id_exercicio': e.idExercicio,
      'series': ?e.series,
      'repeticoes': ?e.repeticoes,
      'carga': ?e.carga,
      'duracao_minutos': ?e.duracaoMinutos,
      'duracao_segundos': ?e.duracaoSegundos,
    };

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

  /// Treinos personalizados (`GET /treinos?origem=personalizado`), com o nome
  /// do aluno e do professor de cada um.
  Future<List<TreinoPersonalizadoAdminItem>> buscarTreinosPersonalizados();

  /// Um treino (`GET /treinos/:id`), com aluno e professor quando é
  /// personalizado. O admin lê qualquer treino.
  Future<TreinoLivreDetalheAdminData> buscarTreino(int id);

  /// Todos os alunos / professores, para escolher ao montar um treino.
  Future<List<PessoaAdminItem>> buscarAlunosParaSelecao();
  Future<List<PessoaAdminItem>> buscarProfessoresParaSelecao();

  /// Cria um treino personalizado (`POST /treinos`). O Admin liga qualquer
  /// aluno e professor: não exige vínculo ativo.
  Future<void> criarTreinoPersonalizado({
    required String nome,
    required String tipo,
    required int idAluno,
    required int idProfessor,
    required List<ExercicioDoTreinoLivre> exercicios,
  });

  /// Altera um treino personalizado (`PATCH /treinos/:id`), inclusive o aluno
  /// e o professor, que trocam juntos. Sem [tipo], o tipo atual permanece.
  Future<void> atualizarTreinoPersonalizado(
    int id, {
    required String nome,
    String? tipo,
    required int idAluno,
    required int idProfessor,
    required List<ExercicioDoTreinoLivre> exercicios,
  });

  /// Exclui um treino personalizado (`DELETE /treinos/:id`). Treino com
  /// execuções no histórico sobe como [ApiException] `REGISTRO_EM_USO`.
  Future<void> excluirTreinoPersonalizado(int id);

  /// Altera um treino livre (`PATCH /treinos/:id`): nome, tipo e a lista de
  /// exercícios, que **substitui** a anterior (a ordem é a da lista). Sem
  /// [tipo], o tipo atual permanece. Lança [ApiException] em erro.
  Future<void> atualizarTreinoLivre(
    int id, {
    required String nome,
    String? tipo,
    required List<ExercicioDoTreinoLivre> exercicios,
  });

  /// Exclui um treino livre (`DELETE /treinos/:id`). Treino com execuções no
  /// histórico sobe como [ApiException] `REGISTRO_EM_USO` (409).
  Future<void> excluirTreinoLivre(int id);

  /// Altera um exercício (`PATCH /exercicio/:id`). O backend não aceita campo
  /// vazio, então uma descrição em branco **não** é enviada: a atual permanece.
  /// Lança [ApiException] em erro (`NOME_EM_USO`, 404...).
  Future<void> atualizarExercicio(int id, NovoExercicioAdminInput dados);

  /// Exclui um exercício (`DELETE /exercicio/:id`). Exercício usado em treino
  /// sobe como [ApiException] `REGISTRO_EM_USO` (409).
  Future<void> excluirExercicio(int id);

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
///   filtro. O complemento do aluno é o professor do vínculo ativo.
/// - Treinos livres: `GET /treinos/livres`; o detalhe (`/:id`) ainda é pendente.
/// - Exercícios: `GET /exercicio`, `GET /exercicio/:id` e `POST /exercicio`.
/// - Criar treino livre: `POST /treinos`.
/// - Treinos livres: `GET /treinos/livres` e o detalhe em `GET /treinos/livres/:id`.
/// - Exercícios: `GET /exercicio`, `GET /exercicio/:id`, `POST /exercicio`,
///   `PATCH /exercicio/:id` e `DELETE /exercicio/:id`.
/// - Treino livre: criar em `POST /treinos`, editar em `PATCH /treinos/:id` e
///   excluir em `DELETE /treinos/:id`.
/// - Usuários: alunos por `GET /aluno`, uma página de [tamanhoPaginaUsuariosAdmin]
///   por vez, com `status` quando há filtro. Professores ficam vazios: não
///   existe `GET /professor` de listagem. O complemento do aluno é o
///   professor do vínculo ativo (`professor_nome`).
class AdminRepositoryHttp implements AdminRepository {
  const AdminRepositoryHttp(this._api);

  final ApiClient _api;

  @override
  Future<InicioAdminData> buscarInicio() async {
    // O /inicio só lê. Gera antes as aulas de cronograma de hoje (como
    // `buscarAulas`), para que uma aula recorrente recém-criada já apareça.
    final hoje = DateTime.now();
    try {
      await _api.post('/aulas/gerar-recorrencias', {
        'data': '${hoje.year.toString().padLeft(4, '0')}-'
            '${hoje.month.toString().padLeft(2, '0')}-'
            '${hoje.day.toString().padLeft(2, '0')}',
      });
    } on ApiException {
      // Falha na sincronização não deve derrubar o painel; o GET abaixo
      // reporta o erro de rede, se for o caso.
    }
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
    await _api.post('/aulas/gerar-recorrencias', {'data': data});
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
    final itens = await _todosOsItens('/treinos/livres');
    return itens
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
  Future<TreinoLivreDetalheAdminData> buscarTreinoLivre(int id) async =>
      _detalheDoTreino(await _api.get('/treinos/livres/$id'));

  @override
  Future<TreinoLivreDetalheAdminData> buscarTreino(int id) async =>
      _detalheDoTreino(await _api.get('/treinos/$id'));

  TreinoLivreDetalheAdminData _detalheDoTreino(Map<String, dynamic> t) {
    return TreinoLivreDetalheAdminData(
      id: t['id_treino'] as int,
      nome: t['nome'] as String,
      tipo: t['tipo'] as String,
      idAluno: t['id_aluno'] as int?,
      idProfessor: t['id_professor'] as int?,
      alunoNome: t['aluno_nome'] as String?,
      professorNome: t['professor_nome'] as String?,
      exercicios: ((t['exercicios'] as List<dynamic>?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map((e) => ExercicioDoTreinoAdminItem(
                idExercicio: e['id_exercicio'] as int,
                nome: e['nome'] as String,
                dificuldade: e['dificuldade'] as String,
                ordem: e['ordem'] as int,
                tipo: (e['tipo'] as String?) ?? 'musculacao',
                series: e['series'] as int?,
                repeticoes: e['repeticoes'] as int?,
                carga: e['carga'] as String?,
                duracaoMinutos: e['duracao_minutos'] as int?,
                duracaoSegundos: e['duracao_segundos'] as int?,
              ))
          .toList(),
    );
  }

  @override
  Future<List<TreinoPersonalizadoAdminItem>>
      buscarTreinosPersonalizados() async {
    final itens = await _todosOsItens(
      '/treinos',
      filtros: const {'origem': 'personalizado'},
    );
    return itens
        .map((t) => TreinoPersonalizadoAdminItem(
              id: t['id_treino'] as int,
              nome: t['nome'] as String,
              tipo: t['tipo'] as String,
              alunoNome: (t['aluno_nome'] as String?) ?? '',
              professorNome: (t['professor_nome'] as String?) ?? '',
            ))
        .toList();
  }

  @override
  Future<List<PessoaAdminItem>> buscarAlunosParaSelecao() =>
      _todasAsPessoas('/aluno', 'id_aluno');

  @override
  Future<List<PessoaAdminItem>> buscarProfessoresParaSelecao() =>
      _todasAsPessoas('/professor', 'id_professor');

  /// Todas as páginas de uma listagem (o backend limita a 100 por página).
  Future<List<PessoaAdminItem>> _todasAsPessoas(
    String rota,
    String chaveId,
  ) async {
    final itens = await _todosOsItens(rota);
    final pessoas = [
      for (final p in itens)
        PessoaAdminItem(id: p[chaveId] as int, nome: p['nome'] as String),
    ];
    pessoas.sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
    return pessoas;
  }

  Future<List<Map<String, dynamic>>> _todosOsItens(
    String rota, {
    Map<String, String> filtros = const {},
  }) async {
    final itens = <Map<String, dynamic>>[];
    while (true) {
      final json = await _api.get(
        rota,
        query: {...filtros, 'limit': '100', 'offset': '${itens.length}'},
      );
      final pagina = ((json['itens'] as List<dynamic>?) ?? const [])
          .cast<Map<String, dynamic>>();
      itens.addAll(pagina);
      final total = json['total'] as int? ?? itens.length;
      if (pagina.isEmpty || itens.length >= total) return itens;
    }
  }

  List<Map<String, Object>> _exerciciosJson(
    List<ExercicioDoTreinoLivre> exercicios,
  ) => [for (final e in exercicios) exercicioDoTreinoJson(e)];

  @override
  Future<void> criarTreinoPersonalizado({
    required String nome,
    required String tipo,
    required int idAluno,
    required int idProfessor,
    required List<ExercicioDoTreinoLivre> exercicios,
  }) async {
    await _api.post('/treinos', {
      'nome': nome,
      'tipo': tipo,
      'id_aluno': idAluno,
      'id_professor': idProfessor,
      'exercicios': _exerciciosJson(exercicios),
    });
  }

  @override
  Future<void> atualizarTreinoPersonalizado(
    int id, {
    required String nome,
    String? tipo,
    required int idAluno,
    required int idProfessor,
    required List<ExercicioDoTreinoLivre> exercicios,
  }) async {
    await _api.patch('/treinos/$id', {
      'nome': nome,
      'tipo': ?tipo,
      'id_aluno': idAluno,
      'id_professor': idProfessor,
      'exercicios': _exerciciosJson(exercicios),
    });
  }

  @override
  Future<void> excluirTreinoPersonalizado(int id) async {
    await _api.delete('/treinos/$id');
  }

  @override
  Future<List<ExercicioBibliotecaAdminItem>> buscarExercicios() async {
    final itens = await _todosOsItens('/exercicio');
    return itens
        .map((e) => ExercicioBibliotecaAdminItem(
              id: e['id_exercicio'] as int,
              nome: e['nome'] as String,
              dificuldade: e['dificuldade'] as String,
              tipo: (e['tipo'] as String?) ?? 'musculacao',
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
      tipo: (e['tipo'] as String?) ?? 'musculacao',
    );
  }

  @override
  Future<void> criarExercicio(NovoExercicioAdminInput dados) async {
    await _api.post('/exercicio', {
      'nome': dados.nome,
      'instrucoes': dados.instrucoes,
      if (dados.descricao != null) 'descricao': dados.descricao,
      'dificuldade': dados.dificuldade,
      'tipo': dados.tipo,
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
      'exercicios': _exerciciosJson(exercicios),
    });
  }

  @override
  Future<void> atualizarTreinoLivre(
    int id, {
    required String nome,
    String? tipo,
    required List<ExercicioDoTreinoLivre> exercicios,
  }) async {
    await _api.patch('/treinos/$id', {
      'nome': nome,
      'tipo': ?tipo,
      'exercicios': _exerciciosJson(exercicios),
    });
  }

  @override
  Future<void> excluirTreinoLivre(int id) async {
    await _api.delete('/treinos/$id');
  }

  @override
  Future<void> atualizarExercicio(int id, NovoExercicioAdminInput dados) async {
    final descricao = dados.descricao?.trim();
    await _api.patch('/exercicio/$id', {
      'nome': dados.nome,
      'instrucoes': dados.instrucoes,
      'dificuldade': dados.dificuldade,
      if (descricao != null && descricao.isNotEmpty) 'descricao': descricao,
    });
  }

  @override
  Future<void> excluirExercicio(int id) async {
    await _api.delete('/exercicio/$id');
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
        // Professor do vínculo ativo (só em `GET /aluno`).
        complemento: (u['professor_nome'] as String?) ?? '',
      );
    }).toList();
  }
}
