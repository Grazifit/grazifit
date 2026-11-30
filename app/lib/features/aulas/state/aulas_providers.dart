import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/aulas_professor_repository.dart';
import '../../../core/data/repositorios.dart';

/// Dia escolhido na Minha agenda (`AAAA-MM-DD`); nulo = hoje.
final diaAgendaProfessorProvider = StateProvider.autoDispose<String?>(
  (ref) => null,
);

final agendaProfessorProvider = FutureProvider.autoDispose<AgendaProfessor>(
  (ref) => Repositorios.aulasProfessor.agendaDoDia(
    data: ref.watch(diaAgendaProfessorProvider),
  ),
);

final detalheAulaProvider =
    FutureProvider.autoDispose.family<AulaProfessorDetalhe, int>(
  (ref, id) => Repositorios.aulasProfessor.detalhe(id),
);
