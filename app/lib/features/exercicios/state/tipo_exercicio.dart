/// Tipo do exercício (domínio: `musculacao`, `cardio` ou `mobilidade`). O tipo
/// define o que se informa ao pôr o exercício num treino:
///
/// - musculação: séries, repetições e carga;
/// - cardio: duração em minutos;
/// - mobilidade: séries e duração em segundos.
///
/// Exercícios sem tipo informado pela API contam como musculação.
const tiposDeExercicio = <(String, String)>[
  ('musculacao', 'Musculação'),
  ('cardio', 'Cardio'),
  ('mobilidade', 'Mobilidade'),
];

String tipoDeExercicioExibicao(String tipo) => switch (tipo) {
      'musculacao' => 'Musculação',
      'cardio' => 'Cardio',
      'mobilidade' => 'Mobilidade',
      _ => tipo,
    };

/// Resumo da prescrição de um exercício no treino, na forma do [tipo].
///
/// Curto (lista de montagem): "3 × 12 · 20 kg", "30 min", "3 × 30 s".
/// [longo] (detalhe do treino): "3 séries · 12 repetições · 20 kg",
/// "30 minutos", "3 séries · 30 segundos".
String resumoDaPrescricao({
  required String tipo,
  int? series,
  int? repeticoes,
  String? carga,
  int? duracaoMinutos,
  int? duracaoSegundos,
  bool longo = false,
}) {
  switch (tipo) {
    case 'cardio':
      return longo ? '$duracaoMinutos minutos' : '$duracaoMinutos min';
    case 'mobilidade':
      return longo
          ? '$series séries · $duracaoSegundos segundos'
          : '$series × $duracaoSegundos s';
    default:
      return longo
          ? '$series séries · $repeticoes repetições · $carga'
          : '$series × $repeticoes · $carga';
  }
}
