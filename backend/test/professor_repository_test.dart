@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:grazifit_backend/database/database.dart';
import 'package:grazifit_backend/features/pessoas/professor/professor_repository.dart';
import 'package:postgres/postgres.dart' as pg;
import 'package:shared/dtos/endereco_dto.dart';
import 'package:test/test.dart';

/// Variavel do `.env` com a URL do banco de teste. Nunca a DATABASE_URL.
const _variavelBancoDeTeste = 'TEST_DATABASE_URL';

/// Abre o banco de teste. Aborta antes de qualquer conexao ou escrita se o
/// nome do banco nao terminar em `_test`. Nenhuma mensagem traz a URL.
GraziDatabase _abrirBancoDeTeste() {
  final url = Platform.environment[_variavelBancoDeTeste];
  if (url == null || url.isEmpty) {
    throw StateError(
      'TEST_DATABASE_URL nao esta definida no ambiente deste processo.',
    );
  }

  final banco = traduzirDatabaseUrl(url).endpoint.database;
  if (!banco.endsWith('_test')) {
    throw StateError(
      'TEST_DATABASE_URL nao aponta para banco de teste: o nome deve '
      'terminar em _test. Nenhuma escrita foi feita.',
    );
  }

  return GraziDatabase.fromUrl(url);
}

void main() {
  late GraziDatabase db;
  late ProfessorRepository repository;

  /// Vira true so depois que o banco de teste passou na guarda. Os
  /// tearDownAll so apagam com ele ligado.
  var bancoValidado = false;

  const emailUm = 'crud.professor.1@exemplo.test';
  const emailDois = 'crud.professor.2@exemplo.test';

  var contador = 0;
  final marca = 'Rua Professor ${DateTime.now().microsecondsSinceEpoch}';

  EnderecoDto endereco(String rua, {String numero = '100'}) => EnderecoDto(
    rua: rua,
    numero: numero,
    complemento: 'Casa 2',
    bairro: 'Centro',
    cidade: 'Cascavel',
    uf: 'PR',
    cep: '85800000',
  );

  Future<List<EnderecoData>> enderecosCom(String rua) =>
      (db.select(db.endereco)..where((t) => t.rua.equals(rua))).get();

  /// Professor descartavel, sem endereco, com CPF e e-mail inedito.
  Future<ProfessorData> gravarProfessor({EnderecoDto? endereco}) async {
    contador++;
    return repository.create(
      cpf: (91000000000 + contador).toString(),
      senhaHash: 'hash-de-teste',
      nome: 'Professor Integracao',
      telefone: '11900000000',
      email: 'professor.integracao$contador@exemplo.test',
      endereco: endereco,
    );
  }

  setUpAll(() async {
    db = _abrirBancoDeTeste();
    bancoValidado = true;
    repository = ProfessorRepository(db);
    await db.customSelect('SELECT 1').getSingle();
    await db.customStatement(
      "DELETE FROM professor WHERE email IN ('$emailUm', '$emailDois')",
    );
  });

  tearDownAll(() async {
    if (!bancoValidado) return;
    await db.customStatement(
      "DELETE FROM professor WHERE email LIKE '%@exemplo.test'",
    );
    await db.customStatement('DELETE FROM endereco WHERE rua LIKE \$1', [
      '$marca%',
    ]);
    await db.close();
  });

  test('create, read, update e delete persistem no PostgreSQL', () async {
    final criado = await repository.create(
      cpf: '39053344705',
      senhaHash: 'hash-integracao',
      nome: 'Professor Integracao',
      telefone: '11999998888',
      email: emailUm,
    );
    expect(criado.idProfessor, greaterThan(0));
    expect(await repository.cpfEmUso('39053344705'), isTrue);
    expect(await repository.emailEmUso(emailUm), isTrue);

    final encontrado = await repository.buscarPorId(criado.idProfessor);
    expect(encontrado?.nome, 'Professor Integracao');

    final atualizado = await repository.atualizar(
      idProfessor: criado.idProfessor,
      nome: 'Professor Atualizado',
      email: emailDois,
      status: false,
    );
    expect(atualizado?.nome, 'Professor Atualizado');
    expect(atualizado?.email, emailDois);
    expect(atualizado?.status, isFalse);
    expect(
      await repository.emailEmUso(
        emailDois,
        ignorarIdProfessor: criado.idProfessor,
      ),
      isFalse,
    );

    expect(await repository.deletar(criado.idProfessor), isTrue);
    expect(await repository.buscarPorId(criado.idProfessor), isNull);
    expect(await repository.deletar(criado.idProfessor), isFalse);
    expect(
      await repository.atualizar(idProfessor: criado.idProfessor, nome: 'X'),
      isNull,
    );
  });

  group('endereco gravado na mesma transacao do professor', () {
    test('grava endereco e professor ligados por id_endereco', () async {
      final rua = '$marca principal';
      final professor = await gravarProfessor(endereco: endereco(rua));

      final gravados = await enderecosCom(rua);
      expect(gravados, hasLength(1));
      expect(professor.idEndereco, gravados.single.idEndereco);
      expect(gravados.single.cep, '85800000');
      expect(gravados.single.uf, 'PR');
      expect(gravados.single.complemento, 'Casa 2');
      expect(gravados.single.pais, 'Brasil', reason: 'padrao da coluna');
    });

    test('sem endereco, id_endereco fica nulo', () async {
      final professor = await gravarProfessor();

      expect(professor.idEndereco, isNull);
    });

    test('CPF recusado pelo banco desfaz o endereco', () async {
      final cpf = (91000000000 + ++contador).toString();
      await repository.create(
        cpf: cpf,
        senhaHash: 'hash-de-teste',
        nome: 'Dono do CPF',
        telefone: '11900000000',
        email: 'professor.integracao$contador@exemplo.test',
      );

      final rua = '$marca Orfa';
      await expectLater(
        () => repository.create(
          cpf: cpf,
          senhaHash: 'hash-de-teste',
          nome: 'CPF Repetido',
          telefone: '11900000000',
          email: 'professor.integracao${++contador}@exemplo.test',
          endereco: endereco(rua),
        ),
        throwsA(
          isA<pg.ServerException>().having(
            (e) => e.constraintName,
            'constraintName',
            'uq_professor_cpf',
          ),
        ),
      );

      expect(await enderecosCom(rua), isEmpty, reason: 'endereco orfao');
    });
  });

  group('endereco do professor na edicao', () {
    test('troca o endereco existente e mantem o mesmo id_endereco', () async {
      final ruaAnterior = '$marca anterior';
      final ruaTrocada = '$marca trocada';
      final criado = await gravarProfessor(endereco: endereco(ruaAnterior));

      final atualizado = await repository.atualizar(
        idProfessor: criado.idProfessor,
        endereco: endereco(ruaTrocada, numero: '999'),
      );

      expect(atualizado?.idEndereco, criado.idEndereco);
      final trocados = await enderecosCom(ruaTrocada);
      expect(trocados, hasLength(1));
      expect(trocados.single.numero, '999');
      expect(await enderecosCom(ruaAnterior), isEmpty);
    });

    test('sem endereco anterior, cria o endereco e liga ao professor', () async {
      final rua = '$marca sem anterior';
      final criado = await gravarProfessor();
      expect(criado.idEndereco, isNull);

      final atualizado = await repository.atualizar(
        idProfessor: criado.idProfessor,
        endereco: endereco(rua),
      );

      final gravados = await enderecosCom(rua);
      expect(gravados, hasLength(1));
      expect(atualizado?.idEndereco, isNotNull);
      expect(atualizado?.idEndereco, gravados.single.idEndereco);
    });

    test('falha ao gravar o professor na edicao mantem o endereco anterior', () async {
      final ruaOriginal = '$marca original';
      final ruaNova = '$marca nova';
      final ocupante = await gravarProfessor();
      final criado = await gravarProfessor(endereco: endereco(ruaOriginal));

      await expectLater(
        () => repository.atualizar(
          idProfessor: criado.idProfessor,
          email: ocupante.email,
          endereco: endereco(ruaNova),
        ),
        throwsA(
          isA<pg.ServerException>().having(
            (e) => e.constraintName,
            'constraintName',
            'uq_conta_email',
          ),
        ),
      );

      expect(await enderecosCom(ruaNova), isEmpty, reason: 'troca nao desfeita');
      expect(await enderecosCom(ruaOriginal), hasLength(1));
      final depois = await repository.buscarPorId(criado.idProfessor);
      expect(depois?.idEndereco, criado.idEndereco);
    });

    test('id inexistente devolve null sem gravar endereco', () async {
      final rua = '$marca inexistente';

      final resultado = await repository.atualizar(
        idProfessor: 2000000000,
        endereco: endereco(rua),
      );

      expect(resultado, isNull);
      expect(await enderecosCom(rua), isEmpty);
    });
  });
}
