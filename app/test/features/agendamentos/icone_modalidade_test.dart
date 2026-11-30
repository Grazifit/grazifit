import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/features/agendamentos/widgets/icone_modalidade.dart';
import 'package:shared/dtos/aula_serializer.dart' show categoriasAula;

void main() {
  test('musculação usa o ícone de halteres', () {
    expect(iconeDaModalidade('musculacao'), Icons.fitness_center);
  });

  test('cada categoria da aula tem um ícone distinto', () {
    final icones = categoriasAula.map(iconeDaModalidade).toList();

    expect(icones.toSet(), hasLength(categoriasAula.length));
  });

  test('apenas musculação usa o ícone de halteres', () {
    final outras = categoriasAula.where((c) => c != 'musculacao');

    for (final codigo in outras) {
      expect(
        iconeDaModalidade(codigo),
        isNot(Icons.fitness_center),
        reason: codigo,
      );
    }
  });

  test('código desconhecido usa o ícone de halteres', () {
    expect(iconeDaModalidade('inexistente'), Icons.fitness_center);
  });
}
