@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:drift/drift.dart' show DriftWrappedException, Variable;
import 'package:grazifit_backend/database/database.dart';
import 'package:grazifit_backend/features/pessoas/aluno/aluno_controller.dart'
    show resumoDaFalhaParaLog;
import 'package:grazifit_backend/shared/erros/tradutor_erro_banco.dart';
import 'package:postgres/postgres.dart' as pg;
import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:grazifit_backend/features/pessoas/aluno/aluno_repository.dart';
import 'package:grazifit_backend/features/pessoas/endereco/endereco_repository.dart';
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
  late AlunoRepository repositorio;

  var contador = 0;

  /// Vira true so depois que o banco de teste passou na guarda. Os
  /// tearDownAll so apagam com ele ligado.
  var bancoValidado = false;

  /// Insere um aluno descartavel com a data pedida e devolve o que o banco
  /// gravou, no formato `AAAA-MM-DD`.
  Future<String> gravarELer(DateTime dataNascimento) async {
    contador++;
    final linha = await repositorio.create(
      cpf: (90000000000 + contador).toString(),
      senhaHash: 'hash-de-teste',
      nome: 'Aluno Integracao',
      dataNascimento: dataNascimento,
      telefone: '11900000000',
      email: 'integracao$contador@exemplo.test',
    );

    final d = linha.dataNascimento;
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  setUpAll(() async {
    db = _abrirBancoDeTeste();
    bancoValidado = true;
    repositorio = AlunoRepository(db);

    try {
      await db.customSelect('SELECT 1').getSingle();
    } catch (e) {
      fail(
        'nao foi possivel conectar ao banco de teste.\n'
        'rode antes:  docker compose up -d\n'
        'e confira a TEST_DATABASE_URL no .env (a URL nao e impressa).\n'
        'tipo do erro: ${e.runtimeType}',
      );
    }
  });

  tearDownAll(() async {
    if (!bancoValidado) return;
    await db.customStatement(
      "DELETE FROM aluno WHERE email LIKE '%@exemplo.test'",
    );
    await db.close();
  });

  group('data civil nao desloca — regressao', () {
    // O epoch do tipo `date` do Postgres e 2000-01-01. Antes da correcao,
    // TODA data anterior a ele era gravada um dia depois: o encoder conta
    // dias a partir do epoch usando `PgDate.toDateTime()`, e num fuso a
    // oeste de UTC a meia-noite local deixa um resto de +3h que, em
    // contagem negativa, trunca em direcao ao zero.
    //
    // As duas primeiras sao a fronteira exata. Se a correcao regredir, sao
    // elas que quebram primeiro.
    final casos = <String, DateTime>{
      '1999-12-30': (DateTime(1999, 12, 30)),
      '1999-12-31': (DateTime(1999, 12, 31)),
      '2000-01-01': (DateTime(2000, 1, 1)),
      '2000-01-02': (DateTime(2000, 1, 2)),
      '1995-03-20': (DateTime(1995, 3, 20)),
      '1970-01-01': (DateTime(1970, 1, 1)),
      '1940-06-15': (DateTime(1940, 6, 15)),
      '2024-02-29': (DateTime(2024, 2, 29)),
      '2001-11-02': (DateTime(2001, 11, 2)),
    };

    casos.forEach((esperado, enviado) {
      test('$esperado grava exatamente $esperado', () async {
        expect(await gravarELer(enviado), esperado);
      });
    });

    test('data anterior ao epoch nao ganha um dia', () async {
      // O caso que o defeito produzia: 1995-03-20 virava 1995-03-21.
      expect(await gravarELer(DateTime(1995, 3, 20)), isNot('1995-03-21'));
    });
  });

  group('log de falha do banco nao traz dado pessoal', () {
    test('NOT NULL com detail: o resumo traz so o sqlstate', () async {
      const cpf = '90000000777';
      Object? falha;
      try {
        await db.customStatement(
          'INSERT INTO aluno (cpf, senha_hash, data_nascimento, telefone, email) '
          "VALUES ('$cpf', 'hash', '2000-01-01', '11999991111', "
          "'log.b4@exemplo.test')",
        );
      } catch (e) {
        falha = e;
      }

      final causa = falha is DriftWrappedException ? falha.cause : falha;
      expect(causa, isA<pg.ServerException>());
      final detail = (causa as pg.ServerException).detail;
      expect(detail, contains(cpf), reason: 'premissa: o detail traz o CPF');

      final resumo = resumoDaFalhaParaLog(falha!);
      expect(resumo, contains('sqlstate=23502'));
      expect(resumo, isNot(contains(cpf)));
      expect(resumo, isNot(contains(detail!)));
    });
  });

  group('constraints respondem', () {
    test('CPF duplicado levanta 23505 em uq_aluno_cpf', () async {
      const cpf = '90000000999';
      Future<void> inserir(String email) => repositorio.create(
        cpf: cpf,
        senhaHash: 'hash-de-teste',
        nome: 'Duplicado',
        dataNascimento: DateTime(1990, 5, 5),
        telefone: '11900000000',
        email: email,
      );

      await inserir('dup1@exemplo.test');

      // O repository NAO traduz: a excecao sobe crua, e quem lhe da
      // nome e o tradutor unico, no ponto que conhece HTTP.
      await expectLater(
        () => inserir('dup2@exemplo.test'),
        throwsA(
          isA<Object>().having(
            (e) => (e as dynamic).constraintName,
            'constraintName',
            'uq_aluno_cpf',
          ),
        ),
      );
    });

    test('emailEmUso enxerga e-mail de aluno', () async {
      contador++;
      const email = 'ocupado@exemplo.test';
      await repositorio.create(
        cpf: (90000000000 + contador).toString(),
        senhaHash: 'hash-de-teste',
        nome: 'Ocupa',
        dataNascimento: DateTime(1990, 5, 5),
        telefone: '11900000000',
        email: email,
      );

      expect(await repositorio.emailEmUso(email), isTrue);
      expect(await repositorio.emailEmUso('livre@exemplo.test'), isFalse);
    });

    test('cpfEmUso responde sobre a tabela aluno', () async {
      contador++;
      final cpf = (90000000000 + contador).toString();
      await repositorio.create(
        cpf: cpf,
        senhaHash: 'hash-de-teste',
        nome: 'Ocupa CPF',
        dataNascimento: DateTime(1990, 5, 5),
        telefone: '11900000000',
        email: 'ocupacpf@exemplo.test',
      );

      expect(await repositorio.cpfEmUso(cpf), isTrue);
      expect(await repositorio.cpfEmUso('90000000998'), isFalse);
    });
  });

  group('paginacao', () {
    /// Roda [consultas] numa foto fixa do banco.
    ///
    /// O `dart test` roda os arquivos em paralelo, e outros testes (ex.:
    /// `schema_verificacao_test.dart`) inserem e apagam alunos ao mesmo
    /// tempo. Sem a foto, a contagem e cada pagina veem a tabela em
    /// momentos diferentes e o teste falha sem defeito na paginacao.
    Future<T> numaFotoDoBanco<T>(Future<T> Function() consultas) =>
        db.transaction(() async {
          await db.customStatement(
            'SET TRANSACTION ISOLATION LEVEL REPEATABLE READ',
          );
          return consultas();
        });

    test('paginas nao se sobrepoem nem perdem registro', () async {
      // Todos com o MESMO nome: sem o desempate por id, a ordem entre eles
      // nao e garantida e uma pagina poderia repetir o que a anterior trouxe.
      for (var i = 0; i < 5; i++) {
        contador++;
        await repositorio.create(
          cpf: (90000000000 + contador).toString(),
          senhaHash: 'hash-de-teste',
          nome: 'Aluno Integracao',
          dataNascimento: DateTime(1995, 3, 20),
          telefone: '11900000000',
          email: 'integracao$contador@exemplo.test',
        );
      }

      final (:total, :vistos) = await numaFotoDoBanco(() async {
        final total = await repositorio.countAlunos();
        final vistos = <int>[];
        for (var offset = 0; offset < total; offset += 2) {
          final pagina = await repositorio.buscarAlunos(
            limit: 2,
            offset: offset,
          );
          expect(pagina.length, lessThanOrEqualTo(2));
          vistos.addAll(pagina.map((a) => a.idAluno));
        }
        return (total: total, vistos: vistos);
      });

      expect(vistos.toSet(), hasLength(vistos.length), reason: 'repetido');
      expect(vistos, hasLength(total), reason: 'faltou registro');
    });

    test('offset alem do fim devolve lista vazia', () async {
      final pagina = await numaFotoDoBanco(() async {
        final total = await repositorio.countAlunos();
        return repositorio.buscarAlunos(limit: 20, offset: total + 10);
      });

      expect(pagina, isEmpty);
    });

    test('filtro de situacao: total e paginas so trazem o filtro', () async {
      Future<int> novoAluno({required bool ativo}) async {
        contador++;
        final linha = await repositorio.create(
          cpf: (90000000000 + contador).toString(),
          senhaHash: 'hash-de-teste',
          nome: 'Filtro Situacao',
          dataNascimento: DateTime(1995, 3, 20),
          telefone: '11900000000',
          email: 'situacao$contador@exemplo.test',
        );
        if (!ativo) {
          await repositorio.alterarStatus(linha.idAluno, status: false);
        }
        return linha.idAluno;
      }

      final idsAtivos = <int>{
        for (var i = 0; i < 3; i++) await novoAluno(ativo: true),
      };
      final idsInativos = <int>{
        for (var i = 0; i < 2; i++) await novoAluno(ativo: false),
      };

      final (
        :totalAtivos,
        :totalInativos,
        :totalGeral,
        :ativosPaginados,
        :inativosPaginados,
      ) = await numaFotoDoBanco(() async {
        final totalAtivos = await repositorio.countAlunos(ativo: true);
        final totalInativos = await repositorio.countAlunos(ativo: false);
        final totalGeral = await repositorio.countAlunos();

        Future<List<AlunoData>> paginar({
          required bool ativo,
          required int total,
        }) async {
          final todos = <AlunoData>[];
          for (var offset = 0; offset < total; offset += 2) {
            todos.addAll(
              await repositorio.buscarAlunos(
                limit: 2,
                offset: offset,
                ativo: ativo,
              ),
            );
          }
          return todos;
        }

        return (
          totalAtivos: totalAtivos,
          totalInativos: totalInativos,
          totalGeral: totalGeral,
          ativosPaginados: await paginar(ativo: true, total: totalAtivos),
          inativosPaginados: await paginar(ativo: false, total: totalInativos),
        );
      });

      expect(totalAtivos + totalInativos, totalGeral);
      expect(ativosPaginados.every((a) => a.status), isTrue);
      expect(inativosPaginados.every((a) => !a.status), isTrue);
      expect(
        ativosPaginados.map((a) => a.idAluno).toSet(),
        hasLength(totalAtivos),
        reason: 'repetido ou faltou registro',
      );
      expect(
        inativosPaginados.map((a) => a.idAluno).toSet(),
        hasLength(totalInativos),
        reason: 'repetido ou faltou registro',
      );
      expect(
        ativosPaginados.map((a) => a.idAluno).toSet(),
        containsAll(idsAtivos),
      );
      expect(
        inativosPaginados.map((a) => a.idAluno).toSet(),
        containsAll(idsInativos),
      );
    });
  });

  group('endereco na mesma transacao do aluno', () {
    final marca = 'Rua Integracao ${DateTime.now().microsecondsSinceEpoch}';

    EnderecoDto endereco(String rua) => EnderecoDto(
      rua: rua,
      numero: '100',
      complemento: 'Casa 2',
      bairro: 'Centro',
      cidade: 'Cascavel',
      uf: 'PR',
      cep: '85800000',
    );

    Future<List<EnderecoData>> enderecosCom(String rua) =>
        (db.select(db.endereco)..where((t) => t.rua.equals(rua))).get();

    tearDownAll(() async {
      if (!bancoValidado) return;
      await db.customStatement('DELETE FROM endereco WHERE rua LIKE \$1', [
        '$marca%',
      ]);
    });

    test('grava endereco e aluno ligados por id_endereco', () async {
      contador++;
      final rua = '$marca A';
      final aluno = await repositorio.create(
        cpf: (90000000000 + contador).toString(),
        senhaHash: 'hash-de-teste',
        nome: 'Aluno Endereco',
        dataNascimento: DateTime(1995, 3, 20),
        telefone: '11900000000',
        email: 'integracao$contador@exemplo.test',
        endereco: endereco(rua),
      );

      final gravados = await enderecosCom(rua);
      expect(gravados, hasLength(1));
      expect(aluno.idEndereco, gravados.single.idEndereco);
      expect(gravados.single.cep, '85800000');
      expect(gravados.single.uf, 'PR');
      expect(gravados.single.complemento, 'Casa 2');
      expect(gravados.single.pais, 'Brasil', reason: 'padrao da coluna');
    });

    test('sem endereco, id_endereco fica nulo', () async {
      contador++;
      final aluno = await repositorio.create(
        cpf: (90000000000 + contador).toString(),
        senhaHash: 'hash-de-teste',
        nome: 'Aluno Sem Endereco',
        dataNascimento: DateTime(1995, 3, 20),
        telefone: '11900000000',
        email: 'integracao$contador@exemplo.test',
      );

      expect(aluno.idEndereco, isNull);
    });

    test('CPF recusado pelo banco desfaz o endereco', () async {
      contador++;
      final cpf = (90000000000 + contador).toString();
      await repositorio.create(
        cpf: cpf,
        senhaHash: 'hash-de-teste',
        nome: 'Dono do CPF',
        dataNascimento: DateTime(1995, 3, 20),
        telefone: '11900000000',
        email: 'integracao$contador@exemplo.test',
      );

      final rua = '$marca Orfa';
      contador++;
      await expectLater(
        () => repositorio.create(
          cpf: cpf,
          senhaHash: 'hash-de-teste',
          nome: 'CPF Repetido',
          dataNascimento: DateTime(1995, 3, 20),
          telefone: '11900000000',
          email: 'integracao$contador@exemplo.test',
          endereco: endereco(rua),
        ),
        throwsA(
          isA<pg.ServerException>().having(
            (e) => e.constraintName,
            'constraintName',
            'uq_aluno_cpf',
          ),
        ),
      );

      expect(await enderecosCom(rua), isEmpty, reason: 'endereco orfao');
    });
  });

  group('edicao, status e exclusao', () {
    Future<AlunoData> novoAluno() {
      contador++;
      return repositorio.create(
        cpf: (90000000000 + contador).toString(),
        senhaHash: 'hash-de-teste',
        nome: 'Aluno Integracao',
        dataNascimento: DateTime(1995, 3, 20),
        telefone: '11900000000',
        email: 'integracao$contador@exemplo.test',
      );
    }

    test('atualizar muda so o que veio', () async {
      final aluno = await novoAluno();

      final editado = await repositorio.atualizar(
        aluno.idAluno,
        telefone: '11911112222',
      );

      expect(editado!.telefone, '11911112222');
      expect(editado.nome, aluno.nome);
      expect(editado.email, aluno.email);
    });

    test('grava restricao_medica e observacao_saude', () async {
      final aluno = await novoAluno();

      final editado = await repositorio.atualizar(
        aluno.idAluno,
        restricaoMedica: 'Asma',
        observacaoSaude: 'Usar bombinha',
      );

      expect(editado!.restricaoMedica, 'Asma');
      expect(editado.observacaoSaude, 'Usar bombinha');
    });

    test('campo nulo nao muda o valor ja gravado', () async {
      final aluno = await novoAluno();
      await repositorio.atualizar(
        aluno.idAluno,
        restricaoMedica: 'Asma',
        observacaoSaude: 'Bombinha',
      );

      final editado = await repositorio.atualizar(
        aluno.idAluno,
        observacaoSaude: 'Nova observacao',
      );

      expect(editado!.restricaoMedica, 'Asma');
      expect(editado.observacaoSaude, 'Nova observacao');
    });

    test('vazio grava NULL', () async {
      final aluno = await novoAluno();
      await repositorio.atualizar(aluno.idAluno, restricaoMedica: 'Asma');

      final editado = await repositorio.atualizar(
        aluno.idAluno,
        restricaoMedica: '',
      );

      expect(editado!.restricaoMedica, isNull);
    });
    test('atualizar aluno inexistente devolve null', () async {
      expect(await repositorio.atualizar(-1, nome: 'X'), isNull);
    });

    test('emailEmUso ignora o proprio aluno quando pedido', () async {
      final aluno = await novoAluno();

      expect(await repositorio.emailEmUso(aluno.email), isTrue);
      expect(
        await repositorio.emailEmUso(aluno.email, excetoIdAluno: aluno.idAluno),
        isFalse,
      );
    });

    test('alterarStatus inativa e reativa sem apagar', () async {
      final aluno = await novoAluno();

      expect(
        await repositorio.alterarStatus(aluno.idAluno, status: false),
        isTrue,
      );
      expect(
        (await repositorio.buscarAlunoPorId(aluno.idAluno))!.status,
        isFalse,
      );

      expect(
        await repositorio.alterarStatus(aluno.idAluno, status: true),
        isTrue,
      );
      expect(
        (await repositorio.buscarAlunoPorId(aluno.idAluno))!.status,
        isTrue,
      );
    });

    test('excluir sem historico apaga a linha', () async {
      final aluno = await novoAluno();

      expect(await repositorio.excluir(aluno.idAluno), isTrue);
      expect(await repositorio.buscarAlunoPorId(aluno.idAluno), isNull);
      expect(await repositorio.excluir(aluno.idAluno), isFalse);
    });

    test('excluir com historico: banco recusa -> REGISTRO_EM_USO', () async {
      final aluno = await novoAluno();
      await db.customStatement(
        'INSERT INTO avaliacao (id_aluno, peso, altura) VALUES (\$1, 70, 1.75)',
        [aluno.idAluno],
      );

      try {
        await expectLater(
          () => repositorio.excluir(aluno.idAluno),
          throwsA(
            isA<pg.ServerException>()
                .having((e) => e.code, 'code', '23001')
                .having(
                  (e) => traduzirErroBanco(e),
                  'traducao',
                  CodigoErro.registroEmUso,
                ),
          ),
        );
        expect(
          await repositorio.buscarAlunoPorId(aluno.idAluno),
          isNotNull,
          reason: 'a recusa nao pode apagar nada',
        );
      } finally {
        // Sem isto o tearDownAll nao consegue apagar o aluno (RESTRICT).
        await db.customStatement('DELETE FROM avaliacao WHERE id_aluno = \$1', [
          aluno.idAluno,
        ]);
      }
    });
  });

  group('remocao do endereco pelo PATCH', () {
    final marca = 'Rua Remocao ${DateTime.now().microsecondsSinceEpoch}';

    EnderecoDto endereco(String rua) => EnderecoDto(
      rua: rua,
      numero: '400',
      bairro: 'Centro',
      cidade: 'Cascavel',
      uf: 'PR',
      cep: '85800000',
    );

    Future<List<EnderecoData>> enderecosCom(String rua) =>
        (db.select(db.endereco)..where((t) => t.rua.equals(rua))).get();

    Future<AlunoData> novoAluno({EnderecoDto? comEndereco}) {
      contador++;
      return repositorio.create(
        cpf: (90000000000 + contador).toString(),
        senhaHash: 'hash-de-teste',
        nome: 'Aluno Remocao',
        dataNascimento: DateTime(1995, 3, 20),
        telefone: '11900000000',
        email: 'integracao$contador@exemplo.test',
        endereco: comEndereco,
      );
    }

    tearDownAll(() async {
      if (!bancoValidado) return;
      await db.customStatement('DELETE FROM endereco WHERE rua LIKE \$1', [
        '$marca%',
      ]);
    });

    test('remove o vinculo e apaga a linha de endereco; aluno fica', () async {
      final rua = '$marca admin';
      final aluno = await novoAluno(comEndereco: endereco(rua));

      final editado = await repositorio.atualizar(
        aluno.idAluno,
        removerEndereco: true,
      );

      expect(editado!.idEndereco, isNull);
      expect(await enderecosCom(rua), isEmpty);
      final lido = await repositorio.buscarAlunoPorId(aluno.idAluno);
      expect(lido, isNotNull, reason: 'o aluno continua gravado');
      expect(lido!.idEndereco, isNull);
    });

    test('remocao junto de telefone grava os dois na mesma chamada', () async {
      final rua = '$marca com telefone';
      final aluno = await novoAluno(comEndereco: endereco(rua));

      final editado = await repositorio.atualizar(
        aluno.idAluno,
        telefone: '11922223333',
        removerEndereco: true,
      );

      expect(editado!.telefone, '11922223333');
      expect(editado.idEndereco, isNull);
      expect(await enderecosCom(rua), isEmpty);
    });

    test('sem endereco ligado: remocao devolve o aluno sem erro', () async {
      final aluno = await novoAluno();

      final editado = await repositorio.atualizar(
        aluno.idAluno,
        removerEndereco: true,
      );

      expect(editado!.idAluno, aluno.idAluno);
      expect(editado.idEndereco, isNull);
    });

    test('aluno inexistente com remocao devolve null', () async {
      expect(await repositorio.atualizar(-1, removerEndereco: true), isNull);
    });

    test('falha ao apagar o endereco desfaz o vinculo e o telefone', () async {
      final rua = '$marca falha';
      final aluno = await novoAluno(comEndereco: endereco(rua));
      final falhando = AlunoRepository(
        db,
        enderecos: _EnderecoQueFalhaAoApagar(db),
      );

      await expectLater(
        () => falhando.atualizar(
          aluno.idAluno,
          telefone: '11933334444',
          removerEndereco: true,
        ),
        throwsA(predicate((e) => e.toString().contains('falha simulada'))),
      );

      final lido = await repositorio.buscarAlunoPorId(aluno.idAluno);
      expect(lido!.idEndereco, aluno.idEndereco, reason: 'vinculo mantido');
      expect(lido.telefone, aluno.telefone, reason: 'telefone nao trocado');
      expect(await enderecosCom(rua), hasLength(1));
    });
  });

  group('atualizacao do proprio aluno com endereco', () {
    final marca = 'Rua Perfil ${DateTime.now().microsecondsSinceEpoch}';

    EnderecoDto endereco(String rua) => EnderecoDto(
      rua: rua,
      numero: '200',
      bairro: 'Centro',
      cidade: 'Cascavel',
      uf: 'PR',
      cep: '85800000',
    );

    Future<List<EnderecoData>> enderecosCom(String rua) =>
        (db.select(db.endereco)..where((t) => t.rua.equals(rua))).get();

    Future<AlunoData> novoAluno({EnderecoDto? comEndereco}) {
      contador++;
      return repositorio.create(
        cpf: (90000000000 + contador).toString(),
        senhaHash: 'hash-de-teste',
        nome: 'Aluno Perfil',
        dataNascimento: DateTime(1995, 3, 20),
        telefone: '11900000000',
        email: 'integracao$contador@exemplo.test',
        endereco: comEndereco,
      );
    }

    tearDownAll(() async {
      if (!bancoValidado) return;
      await db.customStatement(
        'DELETE FROM aluno WHERE id_endereco IN '
        '(SELECT id_endereco FROM endereco WHERE rua LIKE \$1)',
        ['$marca%'],
      );
      await db.customStatement('DELETE FROM endereco WHERE rua LIKE \$1', [
        '$marca%',
      ]);
    });

    test('sem endereco anterior, cria o endereco e liga ao aluno', () async {
      final aluno = await novoAluno();
      final rua = '$marca criado';

      final editado = await repositorio.atualizar(
        aluno.idAluno,
        telefone: '11911112222',
        endereco: endereco(rua),
      );

      final gravados = await enderecosCom(rua);
      expect(gravados, hasLength(1));
      expect(editado!.idEndereco, gravados.single.idEndereco);
      expect(editado.telefone, '11911112222');
    });

    test('com endereco anterior, troca as colunas e mantem o id', () async {
      final ruaAntiga = '$marca antiga';
      final ruaNova = '$marca nova';
      final aluno = await novoAluno(comEndereco: endereco(ruaAntiga));
      final idAntigo = aluno.idEndereco;

      final editado = await repositorio.atualizar(
        aluno.idAluno,
        endereco: endereco(ruaNova),
      );

      expect(editado!.idEndereco, idAntigo);
      expect(await enderecosCom(ruaAntiga), isEmpty);
      final gravados = await enderecosCom(ruaNova);
      expect(gravados.single.idEndereco, idAntigo);
    });

    test('falha ao gravar o aluno desfaz a troca do endereco', () async {
      final ruaAntiga = '$marca original';
      final ruaNova = '$marca rejeitada';
      final aluno = await novoAluno(comEndereco: endereco(ruaAntiga));
      final outro = await novoAluno();

      // E-mail de outro aluno: o banco recusa (23505) depois do endereco.
      await expectLater(
        () => repositorio.atualizar(
          aluno.idAluno,
          email: outro.email,
          endereco: endereco(ruaNova),
        ),
        throwsA(
          isA<pg.ServerException>().having((e) => e.code, 'code', '23505'),
        ),
      );

      expect(
        await enderecosCom(ruaNova),
        isEmpty,
        reason: 'endereco nao trocado',
      );
      expect(await enderecosCom(ruaAntiga), hasLength(1));
    });

    test('leitura do endereco pelo id_endereco do aluno', () async {
      final rua = '$marca lido';
      final aluno = await novoAluno(comEndereco: endereco(rua));

      final lido = await repositorio.buscarEndereco(aluno.idEndereco!);

      expect(lido!.rua, rua);
      expect(lido.idEndereco, aluno.idEndereco);
    });

    test('aluno sem endereco fica com id_endereco nulo', () async {
      final aluno = await novoAluno();

      expect(aluno.idEndereco, isNull);
    });

    test('id de endereco inexistente devolve null', () async {
      expect(await repositorio.buscarEndereco(-1), isNull);
    });

    test('aluno inexistente com endereco devolve null sem gravar', () async {
      final rua = '$marca fantasma';

      expect(await repositorio.atualizar(-1, endereco: endereco(rua)), isNull);
      expect(await enderecosCom(rua), isEmpty);
    });
  });

  group('edicao pelo admin, senha e exclusao com endereco', () {
    final marca = 'Rua Admin ${DateTime.now().microsecondsSinceEpoch}';

    EnderecoDto endereco(String rua, {String cep = '85800000'}) => EnderecoDto(
      rua: rua,
      numero: '300',
      bairro: 'Centro',
      cidade: 'Cascavel',
      uf: 'PR',
      cep: cep,
    );

    Future<List<EnderecoData>> enderecosCom(String rua) =>
        (db.select(db.endereco)..where((t) => t.rua.equals(rua))).get();

    Future<AlunoData> novoAluno({EnderecoDto? comEndereco}) {
      contador++;
      return repositorio.create(
        cpf: (90000000000 + contador).toString(),
        senhaHash: 'hash-de-teste',
        nome: 'Aluno Admin',
        dataNascimento: DateTime(1995, 3, 20),
        telefone: '11900000000',
        email: 'integracao$contador@exemplo.test',
        endereco: comEndereco,
      );
    }

    tearDownAll(() async {
      if (!bancoValidado) return;
      await db.customStatement(
        'DELETE FROM aluno WHERE id_endereco IN '
        '(SELECT id_endereco FROM endereco WHERE rua LIKE \$1)',
        ['$marca%'],
      );
      await db.customStatement('DELETE FROM endereco WHERE rua LIKE \$1', [
        '$marca%',
      ]);
    });

    test('atualizar grava CPF e data de nascimento', () async {
      final aluno = await novoAluno();
      contador++;
      final cpfNovo = (90000000000 + contador).toString();

      final editado = await repositorio.atualizar(
        aluno.idAluno,
        cpf: cpfNovo,
        dataNascimento: DateTime(1988, 7, 9),
      );

      final lido = await repositorio.buscarAlunoPorId(aluno.idAluno);
      expect(editado!.cpf, cpfNovo);
      expect(lido!.cpf, cpfNovo);
      final d = lido.dataNascimento;
      expect([d.year, d.month, d.day], [1988, 7, 9]);
    });

    test('cpfEmUso ignora o proprio aluno quando pedido', () async {
      final aluno = await novoAluno();

      expect(await repositorio.cpfEmUso(aluno.cpf), isTrue);
      expect(
        await repositorio.cpfEmUso(aluno.cpf, excetoIdAluno: aluno.idAluno),
        isFalse,
      );
    });

    test(
      'CPF de outro aluno: banco recusa e o endereco nao e trocado',
      () async {
        final ruaAntiga = '$marca original';
        final ruaNova = '$marca rejeitada';
        final aluno = await novoAluno(comEndereco: endereco(ruaAntiga));
        final outro = await novoAluno();

        await expectLater(
          () => repositorio.atualizar(
            aluno.idAluno,
            cpf: outro.cpf,
            endereco: endereco(ruaNova),
          ),
          throwsA(
            isA<pg.ServerException>().having(
              (e) => traduzirErroBanco(e),
              'traducao',
              CodigoErro.cpfEmUso,
            ),
          ),
        );

        expect(await enderecosCom(ruaNova), isEmpty);
        expect(await enderecosCom(ruaAntiga), hasLength(1));
        expect(
          (await repositorio.buscarAlunoPorId(aluno.idAluno))!.cpf,
          aluno.cpf,
        );
      },
    );

    test('falha no endereco nao grava o aluno', () async {
      final aluno = await novoAluno();
      contador++;
      final cpfNovo = (90000000000 + contador).toString();
      final rua = '$marca cep ruim';

      // CEP fora do CHECK: o banco recusa o endereco na mesma transacao.
      await expectLater(
        () => repositorio.atualizar(
          aluno.idAluno,
          cpf: cpfNovo,
          nome: 'Nome Que Nao Fica',
          endereco: endereco(rua, cep: '8580000X'),
        ),
        throwsA(isA<pg.ServerException>()),
      );

      final lido = await repositorio.buscarAlunoPorId(aluno.idAluno);
      expect(lido!.cpf, aluno.cpf);
      expect(lido.nome, aluno.nome);
      expect(lido.idEndereco, isNull);
      expect(await enderecosCom(rua), isEmpty);
    });

    test('atualizarSenha troca o hash e revoga as sessoes abertas', () async {
      final aluno = await novoAluno();
      final jti = DateTime.now().microsecondsSinceEpoch
          .toRadixString(16)
          .padLeft(64, 'd');
      await db.customStatement(
        'INSERT INTO sessao_auth (jti_hash, papel, id_usuario, expira_em) '
        "VALUES (\$1, 'aluno', \$2, now() + interval '1 hour')",
        [jti, aluno.idAluno],
      );

      try {
        expect(
          await repositorio.atualizarSenha(
            aluno.idAluno,
            senhaHash: 'hash-novo',
          ),
          isTrue,
        );

        final lido = await repositorio.buscarAlunoPorId(aluno.idAluno);
        expect(lido!.senhaHash, 'hash-novo');
        final ativas = await db
            .customSelect(
              'SELECT count(*)::int AS total FROM sessao_auth '
              "WHERE papel = 'aluno' AND id_usuario = \$1 "
              'AND revogada_em IS NULL',
              variables: [Variable.withInt(aluno.idAluno)],
            )
            .getSingle();
        expect(ativas.read<int>('total'), 0);
      } finally {
        await db.customStatement(
          'DELETE FROM sessao_auth WHERE jti_hash = \$1',
          [jti],
        );
      }
    });

    test('atualizarSenha de aluno inexistente devolve false', () async {
      expect(await repositorio.atualizarSenha(-1, senhaHash: 'x'), isFalse);
    });

    test('excluir sem historico apaga o aluno e o endereco', () async {
      final rua = '$marca excluido';
      final aluno = await novoAluno(comEndereco: endereco(rua));
      expect(await enderecosCom(rua), hasLength(1));

      expect(await repositorio.excluir(aluno.idAluno), isTrue);

      expect(await repositorio.buscarAlunoPorId(aluno.idAluno), isNull);
      expect(await enderecosCom(rua), isEmpty, reason: 'endereco orfao');
    });

    test('excluir com historico nao apaga aluno nem endereco', () async {
      final rua = '$marca historico';
      final aluno = await novoAluno(comEndereco: endereco(rua));
      await db.customStatement(
        'INSERT INTO avaliacao (id_aluno, peso, altura) VALUES (\$1, 70, 1.75)',
        [aluno.idAluno],
      );

      try {
        await expectLater(
          () => repositorio.excluir(aluno.idAluno),
          throwsA(
            isA<pg.ServerException>().having(
              (e) => traduzirErroBanco(e),
              'traducao',
              CodigoErro.registroEmUso,
            ),
          ),
        );
        final lido = await repositorio.buscarAlunoPorId(aluno.idAluno);
        expect(lido, isNotNull);
        expect(lido!.idEndereco, isNotNull);
        expect(await enderecosCom(rua), hasLength(1));
      } finally {
        await db.customStatement('DELETE FROM avaliacao WHERE id_aluno = \$1', [
          aluno.idAluno,
        ]);
      }
    });
  });
}

/// Finge falha no passo de apagar o endereco, para provar o rollback.
class _EnderecoQueFalhaAoApagar extends EnderecoRepository {
  _EnderecoQueFalhaAoApagar(super.db);

  @override
  Future<void> excluir(int idEndereco) async {
    throw StateError('falha simulada ao apagar o endereco');
  }
}
