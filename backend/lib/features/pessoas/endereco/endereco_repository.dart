import 'package:drift/drift.dart';
import 'package:shared/dtos/endereco_dto.dart';

import '../../../database/database.dart';

/// Escrita na tabela `endereco`. Nao abre transacao: quem liga o endereco
/// a uma pessoa chama [inserir] dentro da propria transacao.
class EnderecoRepository {
  final GraziDatabase _db;

  EnderecoRepository(this._db);

  /// Insere [endereco] ja validado e devolve o `id_endereco` gerado.
  Future<int> inserir(EnderecoDto endereco) async {
    final linha = await _db
        .into(_db.endereco)
        .insertReturning(
          EnderecoCompanion.insert(
            rua: endereco.rua,
            numero: endereco.numero,
            complemento: Value(endereco.complemento),
            bairro: endereco.bairro,
            cidade: endereco.cidade,
            uf: endereco.uf,
            cep: endereco.cep,
            pais: Value.absentIfNull(endereco.pais),
          ),
        );
    return linha.idEndereco;
  }

  /// Devolve o endereco com [idEndereco], ou `null` se nao existe.
  Future<EnderecoData?> buscarPorId(int idEndereco) {
    return (_db.select(
      _db.endereco,
    )..where((t) => t.idEndereco.equals(idEndereco))).getSingleOrNull();
  }

  /// Apaga o endereco com [idEndereco]. Nao abre transacao.
  Future<void> excluir(int idEndereco) async {
    await (_db.delete(
      _db.endereco,
    )..where((t) => t.idEndereco.equals(idEndereco))).go();
  }

  /// Troca todas as colunas de [idEndereco] por [endereco] ja validado.
  /// `pais` nulo mantem o valor atual. Nao abre transacao.
  Future<void> atualizar(int idEndereco, EnderecoDto endereco) async {
    await (_db.update(_db.endereco)
          ..where((t) => t.idEndereco.equals(idEndereco)))
        .write(
          EnderecoCompanion(
            rua: Value(endereco.rua),
            numero: Value(endereco.numero),
            complemento: Value(endereco.complemento),
            bairro: Value(endereco.bairro),
            cidade: Value(endereco.cidade),
            uf: Value(endereco.uf),
            cep: Value(endereco.cep),
            pais: Value.absentIfNull(endereco.pais),
          ),
        );
  }
}
