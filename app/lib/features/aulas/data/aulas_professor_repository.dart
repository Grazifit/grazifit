import 'package:shared/dtos/aula_serializer.dart' show dataParaJson;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../agendamentos/data/aula.dart' show Aula;
import '../widgets/cartao_aula.dart' show StatusAula;

/// Aula na agenda do professor, a partir de [Aula].
class AulaProfessor {
  final int idAula;
  final String horario;

  /// Rótulo da categoria (ex.: `Pilates`).
  final String modalidade;

  /// Rótulo do tipo (ex.: `Em grupo`).
  final String tipo;
  final String professor;
  final int vagasOcupadas;
  final int vagasTotais;
  final StatusAula status;

  /// `AAAA-MM-DD` no fuso do aparelho, quando a aula foi cancelada.
  final String? dataCancelamento;

  /// Campos de edição (formulário do admin), lidos do mesmo JSON da aula.
  final int? idProfessor;
  final int? idCronograma;
  final String? codigoCategoria;
  final String? codigoTipo;

  /// `HH:MM`.
  final String? horaInicio;
  final String? horaFim;

  const AulaProfessor({
    required this.idAula,
    required this.horario,
    required this.modalidade,
    required this.tipo,
    required this.professor,
    required this.vagasOcupadas,
    required this.vagasTotais,
    required this.status,
    this.dataCancelamento,
    this.idProfessor,
    this.idCronograma,
    this.codigoCategoria,
    this.codigoTipo,
    this.horaInicio,
    this.horaFim,
  });

  bool get cancelada => status == StatusAula.cancelada;

  factory AulaProfessor.fromJson(Map<String, dynamic> json) {
    final aula = Aula.fromJson(json);
    final cancelamento = json['data_cancelamento'] as String?;
    return AulaProfessor(
      idAula: aula.id,
      horario: '${aula.horarioInicio} - ${aula.horarioFim}',
      modalidade: aula.rotuloCategoria,
      tipo: aula.rotuloTipo,
      professor: aula.professor ?? '',
      vagasOcupadas: aula.vagasOcupadas,
      vagasTotais: aula.vagasTotais,
      status: aula.ativa ? StatusAula.normal : StatusAula.cancelada,
      dataCancelamento: cancelamento == null
          ? null
          : dataParaJson(DateTime.parse(cancelamento).toLocal()),
      idProfessor: json['id_professor'] as int?,
      idCronograma: json['id_cronograma'] as int?,
      codigoCategoria: aula.categoria,
      codigoTipo: aula.tipo,
      horaInicio: aula.horarioInicio,
      horaFim: aula.horarioFim,
    );
  }
}

class AgendaProfessor {
  /// Dia da agenda, `AAAA-MM-DD`.
  final String data;
  final List<AulaProfessor> aulas;

  const AgendaProfessor({required this.data, required this.aulas});
}

/// Aluno agendado em uma aula, como `GET /aulas/<id>/agendamentos` o devolve.
class AlunoNaAula {
  /// Id do agendamento; é ele que a chamada usa.
  final int idAgendamento;
  final int idAluno;
  final String nome;

  /// `agendado`, `presente` ou `faltou`.
  final String status;

  const AlunoNaAula({
    required this.idAgendamento,
    required this.idAluno,
    required this.nome,
    required this.status,
  });

  /// `true` presente, `false` faltou, `null` sem marcação.
  bool? get presenca => switch (status) {
    'presente' => true,
    'faltou' => false,
    _ => null,
  };

  factory AlunoNaAula.fromJson(Map<String, dynamic> json) => AlunoNaAula(
    idAgendamento: json['id_agendamento'] as int,
    idAluno: json['id_aluno'] as int,
    nome: json['nome_aluno'] as String,
    status: json['status'] as String,
  );
}

class AulaProfessorDetalhe {
  final AulaProfessor aula;

  /// Dia da aula, `AAAA-MM-DD`.
  final String data;

  /// Todos os alunos agendados, lidos em todas as páginas.
  final List<AlunoNaAula> alunos;

  /// Total de agendados informado pelo servidor.
  final int totalAlunos;

  const AulaProfessorDetalhe({
    required this.aula,
    required this.data,
    required this.alunos,
    required this.totalAlunos,
  });
}

abstract class AulasProfessorRepository {
  /// Aulas do dia do professor logado; `data` `AAAA-MM-DD`, nulo = hoje.
  Future<AgendaProfessor> agendaDoDia({String? data});

  /// Aula e alunos agendados. Professor de outra aula recebe erro.
  Future<AulaProfessorDetalhe> detalhe(int idAula);

  /// Cancela a aula e, em cascata, os agendamentos.
  Future<void> cancelar(int idAula);

  /// Encerra a chamada com todos os alunos. Chave: id do agendamento;
  /// `true` = presente, `false` = faltou.
  Future<void> encerrarChamada(int idAula, Map<int, bool> presencas);

  /// Corrige a presença de um aluno depois de encerrada a chamada.
  Future<void> corrigirPresenca(
    int idAula,
    int idAgendamento, {
    required bool presente,
  });
}

/// Implementação sobre `/aulas`. Erros chegam como [ApiException] com o
/// `codigo` do servidor.
class AulasProfessorRepositoryHttp implements AulasProfessorRepository {
  const AulasProfessorRepositoryHttp(this._api, this._idProfessor);

  final ApiClient _api;
  final int? Function() _idProfessor;

  /// Máximo aceito pelo backend por página.
  static const _limitePagina = 100;

  int get _id {
    final id = _idProfessor();
    if (id == null) throw const ApiException(statusCode: 401);
    return id;
  }

  @override
  Future<AgendaProfessor> agendaDoDia({String? data}) async {
    final dia = data ?? dataParaJson(DateTime.now());
    final idProfessor = _id;
    await _api.post('/aulas/gerar-recorrencias', {'data': dia});
    final pagina = await _todasAsPaginas(
      '/aulas',
      AulaProfessor.fromJson,
      query: {'data': dia, 'idProfessor': '$idProfessor'},
    );
    return AgendaProfessor(data: dia, aulas: pagina.itens);
  }

  @override
  Future<AulaProfessorDetalhe> detalhe(int idAula) async {
    final aulaJson = await _api.get('/aulas/$idAula');
    final data = aulaJson['data'];
    if (data is! String) {
      throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
    }
    final aula = _converter(() => AulaProfessor.fromJson(aulaJson));
    final alunos = await _todasAsPaginas(
      '/aulas/$idAula/agendamentos',
      AlunoNaAula.fromJson,
    );
    return AulaProfessorDetalhe(
      aula: aula,
      data: data,
      alunos: alunos.itens,
      totalAlunos: alunos.total,
    );
  }

  @override
  Future<void> cancelar(int idAula) async {
    await _api.post('/aulas/$idAula/cancelar', const <String, dynamic>{});
  }

  @override
  Future<void> encerrarChamada(int idAula, Map<int, bool> presencas) async {
    await _api.patch('/aulas/$idAula/chamada', [
      for (final entrada in presencas.entries)
        _presenca(entrada.key, presente: entrada.value),
    ]);
  }

  @override
  Future<void> corrigirPresenca(
    int idAula,
    int idAgendamento, {
    required bool presente,
  }) async {
    await _api.patch('/aulas/$idAula/chamada', [
      _presenca(idAgendamento, presente: presente),
    ]);
  }

  Map<String, Object> _presenca(int idAgendamento, {required bool presente}) =>
      {'id': idAgendamento, 'status': presente ? 'presente' : 'faltou'};

  /// Lê páginas de [caminho] até juntar o `total` informado pelo servidor.
  Future<({List<T> itens, int total})> _todasAsPaginas<T>(
    String caminho,
    T Function(Map<String, dynamic>) fromJson, {
    Map<String, String> query = const {},
  }) async {
    final itens = <T>[];
    var offset = 0;
    while (true) {
      final json = await _api.get(
        caminho,
        query: {
          ...query,
          'limit': '$_limitePagina',
          'offset': '$offset',
        },
      );
      final pagina = _pagina(json, fromJson);
      itens.addAll(pagina.itens);
      offset += pagina.itens.length;
      if (pagina.itens.isEmpty || offset >= pagina.total) {
        return (itens: itens, total: pagina.total);
      }
    }
  }

  ({List<T> itens, int total}) _pagina<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final itens = json['itens'];
    final total = json['total'];
    if (itens is! List || total is! int) {
      throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
    }
    final lidos = _converter(
      () => itens.cast<Map<String, dynamic>>().map(fromJson).toList(),
    );
    return (itens: lidos, total: total);
  }

  /// Converte erro de formato da resposta em [ApiException] tratado.
  T _converter<T>(T Function() converter) {
    try {
      return converter();
    } on TypeError {
      throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
    } on FormatException {
      throw const ApiException(codigo: 'RESPOSTA_INVALIDA');
    }
  }
}
