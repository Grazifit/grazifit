@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:drift/drift.dart' show DriftWrappedException, Variable;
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

  group('listagem paginada e filtro de situacao', () {
    Future<T> numaFotoDoBanco<T>(Future<T> Function() consultas) =>
        db.transaction(() async {
          await db.customStatement(
            'SET TRANSACTION ISOLATION LEVEL REPEATABLE READ',
          );
          return consultas();
        });

    /// Ids na ordem que o proprio banco define: nome, depois id.
    Future<List<int>> ordemDoBanco({bool? ativo}) async {
      final filtro = switch (ativo) {
        null => '',
        true => 'WHERE status = TRUE',
        false => 'WHERE status = FALSE',
      };
      final linhas = await db
          .customSelect(
            'SELECT id_professor FROM professor $filtro '
            'ORDER BY nome ASC, id_professor ASC',
          )
          .get();
      return linhas.map((l) => l.read<int>('id_professor')).toList();
    }

    Future<int> novoProfessor(String nome, {bool ativo = true}) async {
      contador++;
      final criado = await repository.create(
        cpf: (92000000000 + contador).toString(),
        senhaHash: 'hash-de-teste',
        nome: nome,
        telefone: '11900000000',
        email: 'listagem.professor$contador@exemplo.test',
      );
      if (!ativo) {
        await repository.atualizar(
          idProfessor: criado.idProfessor,
          status: false,
        );
      }
      return criado.idProfessor;
    }

    /// Le todas as paginas de 2 em 2, com filtro opcional.
    Future<List<ProfessorData>> paginar({
      required int total,
      bool? ativo,
    }) async {
      final todos = <ProfessorData>[];
      for (var offset = 0; offset < total; offset += 2) {
        todos.addAll(
          await repository.buscarProfessores(
            limit: 2,
            offset: offset,
            ativo: ativo,
          ),
        );
      }
      return todos;
    }

    test('paginas seguem a ordem do banco, sem repetir nem perder', () async {
      // Mesmo nome em tres linhas: o desempate pelo id decide a ordem.
      final empates = [
        await novoProfessor('Professor Listagem Empate'),
        await novoProfessor('Professor Listagem Empate'),
        await novoProfessor('Professor Listagem Empate'),
      ];
      final bianca = await novoProfessor('Professor Listagem Bianca');
      final abel = await novoProfessor('Professor Listagem Abel');

      final leitura = await numaFotoDoBanco(() async {
        final total = await repository.countProfessores();
        final paginado = await paginar(total: total);
        return (
          total: total,
          esperado: await ordemDoBanco(),
          paginado: paginado.map((p) => p.idProfessor).toList(),
        );
      });

      expect(leitura.total, leitura.esperado.length);
      expect(leitura.paginado, leitura.esperado, reason: 'repetido ou perdido');
      expect(leitura.paginado.toSet(), hasLength(leitura.total));
      expect(empates.every(leitura.paginado.contains), isTrue);
      // Abel antes de Bianca, Bianca antes dos empates (nomes so ASCII).
      expect(
        leitura.paginado.indexOf(abel) < leitura.paginado.indexOf(bianca),
        isTrue,
      );
      expect(
        leitura.paginado.indexOf(bianca) <
            leitura.paginado.indexOf(empates.first),
        isTrue,
      );
      expect(
        empates.map(leitura.paginado.indexOf).toList()..sort(),
        equals([
          leitura.paginado.indexOf(empates.first),
          leitura.paginado.indexOf(empates.first) + 1,
          leitura.paginado.indexOf(empates.first) + 2,
        ]),
        reason: 'empates devem ficar juntos e na ordem do id',
      );
    });

    test('filtro de situacao: total e paginas so trazem o filtro', () async {
      final ativos = [
        for (var i = 0; i < 3; i++)
          await novoProfessor('Filtro Listagem Ativo $i'),
      ];
      final inativos = [
        for (var i = 0; i < 2; i++)
          await novoProfessor('Filtro Listagem Inativo $i', ativo: false),
      ];

      final leitura = await numaFotoDoBanco(() async {
        final totalAtivos = await repository.countProfessores(ativo: true);
        final totalInativos = await repository.countProfessores(ativo: false);
        return (
          totalGeral: await repository.countProfessores(),
          totalAtivos: totalAtivos,
          totalInativos: totalInativos,
          paginaAtivos: await paginar(total: totalAtivos, ativo: true),
          paginaInativos: await paginar(total: totalInativos, ativo: false),
          refAtivos: await ordemDoBanco(ativo: true),
          refInativos: await ordemDoBanco(ativo: false),
        );
      });

      expect(leitura.totalAtivos, leitura.refAtivos.length);
      expect(leitura.totalInativos, leitura.refInativos.length);
      expect(leitura.totalGeral, leitura.totalAtivos + leitura.totalInativos);
      expect(leitura.paginaAtivos.map((p) => p.idProfessor), leitura.refAtivos);
      expect(leitura.paginaAtivos.every((p) => p.status), isTrue);
      expect(
        leitura.paginaInativos.map((p) => p.idProfessor),
        leitura.refInativos,
      );
      expect(leitura.paginaInativos.every((p) => !p.status), isTrue);
      expect(ativos.every(leitura.refAtivos.contains), isTrue);
      expect(inativos.every(leitura.refInativos.contains), isTrue);
    });

    test('offset alem do fim devolve lista vazia', () async {
      final pagina = await numaFotoDoBanco(() async {
        final total = await repository.countProfessores();
        return repository.buscarProfessores(limit: 20, offset: total + 10);
      });

      expect(pagina, isEmpty);
    });
  });

  group('gestao pelo admin: senha, exclusao e historico', () {
    test('atualizarSenha troca o hash e revoga as sessoes abertas', () async {
      final professor = await gravarProfessor();
      final jti = DateTime.now().microsecondsSinceEpoch
          .toRadixString(16)
          .padLeft(64, 'e');
      await db.customStatement(
        'INSERT INTO sessao_auth (jti_hash, papel, id_usuario, expira_em) '
        "VALUES (\$1, 'professor', \$2, now() + interval '1 hour')",
        [jti, professor.idProfessor],
      );

      try {
        expect(
          await repository.atualizarSenha(
            professor.idProfessor,
            senhaHash: 'hash-novo',
          ),
          isTrue,
        );

        final lido = await repository.buscarPorId(professor.idProfessor);
        expect(lido!.senhaHash, 'hash-novo');
        final ativas = await db
            .customSelect(
              'SELECT count(*)::int AS total FROM sessao_auth '
              "WHERE papel = 'professor' AND id_usuario = \$1 "
              'AND revogada_em IS NULL',
              variables: [Variable.withInt(professor.idProfessor)],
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

    test('atualizarSenha de professor inexistente devolve false', () async {
      expect(
        await repository.atualizarSenha(-1, senhaHash: 'hash-qualquer'),
        isFalse,
      );
    });

    test('deletar sem historico apaga o professor e o endereco', () async {
      final rua = '$marca excluido';
      final professor = await gravarProfessor(endereco: endereco(rua));
      final idEndereco = professor.idEndereco!;

      expect(await repository.deletar(professor.idProfessor), isTrue);

      expect(await repository.buscarPorId(professor.idProfessor), isNull);
      expect(await repository.buscarEndereco(idEndereco), isNull);
    });

    test('deletar com aula devolve erro 23001 e nao apaga nada', () async {
      final rua = '$marca com aula';
      final professor = await gravarProfessor(endereco: endereco(rua));
      final idEndereco = professor.idEndereco!;
      await db.customStatement(
        'INSERT INTO aula (id_professor, data, hora_inicio, hora_fim, tipo, '
        'categoria, vagas_maxima, status) VALUES (\$1, CURRENT_DATE + 30, '
        "'08:00', '09:00', 'coletiva', 'pilates', 10, TRUE)",
        [professor.idProfessor],
      );

      try {
        final falha = await repository
            .deletar(professor.idProfessor)
            .then<Object?>((_) => null, onError: (Object e) => e);

        final causa = falha is DriftWrappedException ? falha.cause : falha;
        expect(
          causa,
          isA<pg.ServerException>().having((e) => e.code, 'code', '23001'),
        );
        expect(await repository.buscarPorId(professor.idProfessor), isNotNull);
        expect(await repository.buscarEndereco(idEndereco), isNotNull);
      } finally {
        await db.customStatement('DELETE FROM aula WHERE id_professor = \$1', [
          professor.idProfessor,
        ]);
      }
    });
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

    test(
      'sem endereco anterior, cria o endereco e liga ao professor',
      () async {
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
      },
    );

    test(
      'falha ao gravar o professor na edicao mantem o endereco anterior',
      () async {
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

        expect(
          await enderecosCom(ruaNova),
          isEmpty,
          reason: 'troca nao desfeita',
        );
        expect(await enderecosCom(ruaOriginal), hasLength(1));
        final depois = await repository.buscarPorId(criado.idProfessor);
        expect(depois?.idEndereco, criado.idEndereco);
      },
    );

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
