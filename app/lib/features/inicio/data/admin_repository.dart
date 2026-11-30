import 'package:shared/dtos/aula_rotulos.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/datas.dart';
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

  /// Aulas de um dia, para a aba "Aulas".
  Future<List<AulaListaAdminData>> buscarAulas(DateTime dia);

  /// Treinos livres (do sistema), para a aba "Treinos".
  Future<List<TreinoLivreAdminItem>> buscarTreinosLivres();

  /// Um treino livre com seus exercícios, para o detalhe do treino.
  Future<TreinoLivreDetalheAdminData> buscarTreinoLivre(int id);

  /// Biblioteca de exercícios, para a lista "Exercícios".
  Future<List<ExercicioBibliotecaAdminItem>> buscarExercicios();

  /// Um exercício, para o detalhe do exercício.
  Future<ExercicioDetalheAdminItem> buscarExercicio(int id);

  /// Cadastra um exercício (`POST /exercicio`). Lança [ApiException] em erro.
  Future<void> criarExercicio(NovoExercicioAdminInput dados);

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
/// - Treinos livres: `GET /treinos/livres` e o detalhe em `GET /treinos/livres/:id`.
/// - Exercícios: `GET /exercicio`, `GET /exercicio/:id`, `POST /exercicio`,
///   `PATCH /exercicio/:id` e `DELETE /exercicio/:id`.
/// - Treino livre: criar em `POST /treinos`, editar em `PATCH /treinos/:id` e
///   excluir em `DELETE /treinos/:id`.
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
  Future<TreinoLivreDetalheAdminData> buscarTreinoLivre(int id) async {
    final t = await _api.get('/treinos/livres/$id');
    return TreinoLivreDetalheAdminData(
      id: t['id_treino'] as int,
      nome: t['nome'] as String,
      tipo: t['tipo'] as String,
      exercicios: ((t['exercicios'] as List<dynamic>?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map((e) => ExercicioDoTreinoAdminItem(
                idExercicio: e['id_exercicio'] as int,
                nome: e['nome'] as String,
                dificuldade: e['dificuldade'] as String,
                ordem: e['ordem'] as int,
                series: e['series'] as int,
                repeticoes: e['repeticoes'] as int,
                carga: e['carga'] as String,
              ))
          .toList(),
    );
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
  Future<void> atualizarTreinoLivre(
    int id, {
    required String nome,
    String? tipo,
    required List<ExercicioDoTreinoLivre> exercicios,
  }) async {
    await _api.patch('/treinos/$id', {
      'nome': nome,
      'tipo': ?tipo,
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
    final json = await _api.get(
      '/aluno',
      query: {
        'limit': '$tamanhoPaginaUsuariosAdmin',
        'offset': '${(pagina - 1) * tamanhoPaginaUsuariosAdmin}',
        if (ativo != null) 'status': ativo ? 'ativo' : 'inativo',
      },
    );
    final alunos = ((json['itens'] as List<dynamic>?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map((a) {
      final ativo = a['status'] as bool;
      return UsuarioAdminData(
        id: a['id_aluno'] as int,
        nome: a['nome'] as String,
        ativo: ativo,
        statusLegivel: ativo ? 'Ativo' : 'Inativo',
        complemento: '',
      );
    }).toList();

    // TODO(backend): GET /professor (listagem) para preencher professores.
    return UsuariosAdminData(
      alunos: alunos,
      professores: const [],
      total: (json['total'] as int?) ?? alunos.length,
    );
  }
}
