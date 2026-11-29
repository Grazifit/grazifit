import 'package:drift/drift.dart';

/// Espelho da tabela `endereco`, compartilhada por aluno e professor.
class Endereco extends Table {
  IntColumn get idEndereco => integer().autoIncrement()();
  TextColumn get rua => text().withLength(min: 1, max: 150)();
  TextColumn get numero => text().withLength(min: 1, max: 10)();
  TextColumn get complemento => text().withLength(max: 60).nullable()();
  TextColumn get bairro => text().withLength(min: 1, max: 100)();
  TextColumn get cidade => text().withLength(min: 1, max: 100)();
  TextColumn get uf => text().withLength(min: 2, max: 2)();
  TextColumn get cep => text().withLength(min: 8, max: 8)();
  TextColumn get pais =>
      text().withLength(max: 60).withDefault(const Constant('Brasil'))();

  @override
  String get tableName => 'endereco';
}
