import 'package:drift/drift.dart';
import 'package:shared/dtos/endereco_dto.dart';

import '../../../database/database.dart';
import '../endereco/endereco_repository.dart';

/// Acesso à tabela `professor`.
///
/// Não valida e não traduz erro: quem valida é o `ProfessorService`, e a
/// tradução do erro do banco é do `tradutor_erro_banco.dart` (D64).
class ProfessorRepository {
  final GraziDatabase _db;
  final EnderecoRepository _enderecos;

  ProfessorRepository(this._db) : _enderecos = EnderecoRepository(_db);

  /// Grava [endereco] (se houver) e o professor na mesma transação: falha
  /// no professor desfaz o endereço.
  Future<ProfessorData> create({
    required String cpf,
    required String senhaHash,
    required String nome,
    required String telefone,
    required String email,
    int? idAdminCriador,
    EnderecoDto? endereco,
  }) {
    return _db.transaction(() async {
      final idEndereco = endereco == null
          ? null
          : await _enderecos.inserir(endereco);
      return _db
          .into(_db.professor)
          .insertReturning(
            ProfessorCompanion.insert(
              cpf: cpf,
              senhaHash: senhaHash,
              nome: nome,
              telefone: telefone,
              email: email,
              idAdminCriador: Value(idAdminCriador),
              idEndereco: Value(idEndereco),
            ),
          );
    });
  }

  Future<ProfessorData?> buscarPorId(int idProfessor) {
    return (_db.select(
      _db.professor,
    )..where((t) => t.idProfessor.equals(idProfessor))).getSingleOrNull();
  }

  /// Uma pagina de professores, em ordem alfabetica. Com [ativo], so os de
  /// essa situacao; nulo traz todos.
  ///
  /// O desempate por `idProfessor` evita que dois professores com o mesmo
  /// nome troquem de lugar entre consultas e sumam de uma pagina.
  Future<List<ProfessorData>> buscarProfessores({
    required int limit,
    required int offset,
    bool? ativo,
  }) {
    return (_db.select(_db.professor)
          ..where(
            (t) =>
                ativo == null ? const Constant(true) : t.status.equals(ativo),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.nome),
            (t) => OrderingTerm.asc(t.idProfessor),
          ])
          ..limit(limit, offset: offset))
        .get();
  }

  /// Total com a mesma situacao usada por [buscarProfessores].
  Future<int> countProfessores({bool? ativo}) async {
    final total = _db.professor.idProfessor.count();
    final consulta = _db.selectOnly(_db.professor)..addColumns([total]);
    if (ativo != null) {
      consulta.where(_db.professor.status.equals(ativo));
    }
    return (await consulta.getSingle()).read(total)!;
  }

  /// Devolve `null` se o id não existe, sem gravar nada. Com [endereco],
  /// troca o endereço atual ou cria um e o liga ao professor, na mesma
  /// transação: falha ao gravar o professor desfaz o endereço.
  Future<ProfessorData?> atualizar({
    required int idProfessor,
    String? nome,
    String? email,
    String? telefone,
    String? senhaHash,
    bool? status,
    EnderecoDto? endereco,
  }) {
    return _db.transaction(() async {
      final atual = await buscarPorId(idProfessor);
      if (atual == null) return null;

      int? idEnderecoNovo;
      if (endereco != null) {
        final idAtual = atual.idEndereco;
        if (idAtual == null) {
          idEnderecoNovo = await _enderecos.inserir(endereco);
        } else {
          await _enderecos.atualizar(idAtual, endereco);
        }
      }

      final alterarProfessor =
          nome != null ||
          email != null ||
          telefone != null ||
          senhaHash != null ||
          status != null ||
          idEnderecoNovo != null;
      if (alterarProfessor) {
        await (_db.update(
          _db.professor,
        )..where((t) => t.idProfessor.equals(idProfessor))).write(
          ProfessorCompanion(
            nome: nome != null ? Value(nome) : const Value.absent(),
            email: email != null ? Value(email) : const Value.absent(),
            telefone: telefone != null ? Value(telefone) : const Value.absent(),
            senhaHash: senhaHash != null
                ? Value(senhaHash)
                : const Value.absent(),
            status: status != null ? Value(status) : const Value.absent(),
            idEndereco: idEnderecoNovo != null
                ? Value(idEnderecoNovo)
                : const Value.absent(),
          ),
        );
      }

      return buscarPorId(idProfessor);
    });
  }

  /// Devolve o endereco com [idEndereco], ou `null` se nao existe.
  Future<EnderecoData?> buscarEndereco(int idEndereco) =>
      _enderecos.buscarPorId(idEndereco);

  /// Troca o `senha_hash`. O trigger `trg_professor_revoga_sessoes_senha`
  /// revoga as sessoes abertas. Devolve `false` se o id nao existe.
  Future<bool> atualizarSenha(
    int idProfessor, {
    required String senhaHash,
  }) async {
    final afetadas =
        await (_db.update(_db.professor)
              ..where((t) => t.idProfessor.equals(idProfessor)))
            .write(ProfessorCompanion(senhaHash: Value(senhaHash)));
    return afetadas > 0;
  }

  /// Exclusao real, com o endereco ligado ao professor, na mesma transacao.
  /// Devolve `false` se o id nao existe. Professor com historico faz o banco
  /// recusar com `23001`: a transacao desfaz tudo.
  Future<bool> deletar(int idProfessor) {
    return _db.transaction(() async {
      final apagados = await (_db.delete(
        _db.professor,
      )..where((t) => t.idProfessor.equals(idProfessor))).goAndReturn();
      if (apagados.isEmpty) return false;

      final idEndereco = apagados.single.idEndereco;
      if (idEndereco != null) await _enderecos.excluir(idEndereco);
      return true;
    });
  }

  Future<bool> cpfEmUso(String cpf) async {
    final consulta = _db.selectOnly(_db.professor)
      ..addColumns([_db.professor.idProfessor])
      ..where(_db.professor.cpf.equals(cpf))
      ..limit(1);

    return await consulta.getSingleOrNull() != null;
  }

  /// D61: o e-mail é único entre professor, admin e aluno.
  /// [ignorarIdProfessor] evita que o professor "conflite" com o próprio
  /// e-mail ao atualizar.
  Future<bool> emailEmUso(String email, {int? ignorarIdProfessor}) async {
    final emProfessor = _db.selectOnly(_db.professor)
      ..addColumns([_db.professor.idProfessor])
      ..where(_db.professor.email.equals(email))
      ..limit(1);

    if (ignorarIdProfessor != null) {
      emProfessor.where(
        _db.professor.idProfessor.equals(ignorarIdProfessor).not(),
      );
    }

    if (await emProfessor.getSingleOrNull() != null) return true;

    final emAdmin = _db.selectOnly(_db.admin)
      ..addColumns([_db.admin.idAdmin])
      ..where(_db.admin.email.equals(email))
      ..limit(1);

    if (await emAdmin.getSingleOrNull() != null) return true;

    final emAluno = _db.selectOnly(_db.aluno)
      ..addColumns([_db.aluno.idAluno])
      ..where(_db.aluno.email.equals(email))
      ..limit(1);

    return await emAluno.getSingleOrNull() != null;
  }
}
