import 'dart:async';

import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/aulas/data/aulas_professor_repository.dart';
import 'package:grazifit_app/features/aulas/widgets/cartao_aula.dart';

/// Repositório falso: respostas e erros configuráveis, com registro das chamadas.
class RepositorioAulasFalso implements AulasProfessorRepository {
  AgendaProfessor agenda = const AgendaProfessor(data: '2026-11-29', aulas: []);
  AulaProfessorDetalhe? aulaDetalhe;
  ApiException? erroDetalhe;
  ApiException? erroCancelar;
  ApiException? erroChamada;
  ApiException? erroCorrecao;
  /// Se definido, [cancelar] espera este completer antes de responder.
  Completer<void>? travaCancelar;

  /// Agenda por dia; dias ausentes usam [agenda].
  Map<String, AgendaProfessor> porDia = {};

  final List<String> chamadas = [];
  /// Parâmetro `data` de cada consulta de agenda (nulo = hoje).
  final List<String?> datasConsultadas = [];
  Map<int, bool>? presencasEnviadas;
  final List<(int, bool)> correcoes = [];

  @override
  Future<AgendaProfessor> agendaDoDia({String? data}) async {
    chamadas.add('agenda');
    datasConsultadas.add(data);
    return porDia[data] ?? agenda;
  }

  @override
  Future<AulaProfessorDetalhe> detalhe(int idAula) async {
    chamadas.add('detalhe');
    if (erroDetalhe != null) throw erroDetalhe!;
    return aulaDetalhe!;
  }

  @override
  Future<void> cancelar(int idAula) async {
    chamadas.add('cancelar');
    if (travaCancelar != null) await travaCancelar!.future;
    if (erroCancelar != null) throw erroCancelar!;
  }

  @override
  Future<void> encerrarChamada(int idAula, Map<int, bool> presencas) async {
    chamadas.add('encerrar');
    if (erroChamada != null) throw erroChamada!;
    presencasEnviadas = presencas;
  }

  @override
  Future<void> corrigirPresenca(
    int idAula,
    int idAgendamento, {
    required bool presente,
  }) async {
    chamadas.add('corrigir');
    if (erroCorrecao != null) throw erroCorrecao!;
    correcoes.add((idAgendamento, presente));
  }
}

AulaProfessor aulaDeTeste({
  int idAula = 5,
  String horario = '07:00 - 08:00',
  String modalidade = 'Pilates',
  String tipo = 'Em grupo',
  int vagasOcupadas = 3,
  int vagasTotais = 8,
  StatusAula status = StatusAula.normal,
  String? dataCancelamento,
}) => AulaProfessor(
  idAula: idAula,
  horario: horario,
  modalidade: modalidade,
  tipo: tipo,
  professor: 'Carla Dias',
  vagasOcupadas: vagasOcupadas,
  vagasTotais: vagasTotais,
  status: status,
  dataCancelamento: dataCancelamento,
);

AlunoNaAula alunoDeTeste(
  int idAgendamento,
  String nome, {
  String status = 'agendado',
}) => AlunoNaAula(
  idAgendamento: idAgendamento,
  idAluno: idAgendamento + 100,
  nome: nome,
  status: status,
);

AulaProfessorDetalhe detalheDeTeste({
  AulaProfessor? aula,
  List<AlunoNaAula> alunos = const [],
  int? totalAlunos,
}) => AulaProfessorDetalhe(
  aula: aula ?? aulaDeTeste(),
  data: '2026-11-29',
  alunos: alunos,
  totalAlunos: totalAlunos ?? alunos.length,
);
