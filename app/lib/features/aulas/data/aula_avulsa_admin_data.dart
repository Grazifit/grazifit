import 'package:shared/dtos/aula_rotulos.dart';

enum TipoAulaAvulsaAdmin {
  emGrupo('coletiva'),
  personal('individual'),
  experimental('experimental');

  const TipoAulaAvulsaAdmin(this.codigo);

  final String codigo;

  String get rotulo => rotuloTipoAula(codigo);
}

class ProfessorAulaAvulsaOpcao {
  const ProfessorAulaAvulsaOpcao({required this.id, required this.nome});

  final int id;
  final String nome;
}

/// Formato de entrada da tela, pronto para ser encaminhado à camada de estado.
class NovaAulaAvulsaAdmin {
  const NovaAulaAvulsaAdmin({
    required this.data,
    required this.horaInicio,
    required this.horaFim,
    required this.professorId,
    required this.tipo,
    required this.categoria,
    required this.vagasMaxima,
  });

  final DateTime data;
  final String horaInicio;
  final String horaFim;
  final int professorId;
  final TipoAulaAvulsaAdmin tipo;

  /// Código do banco, chave de `rotulosCategoriaAula`.
  final String categoria;
  final int vagasMaxima;
}
