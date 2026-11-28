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
}
