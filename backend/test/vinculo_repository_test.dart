@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:drift/drift.dart' show DriftWrappedException;
import 'package:grazifit_backend/database/database.dart';
import 'package:grazifit_backend/features/pessoas/aluno/aluno_repository.dart';
import 'package:grazifit_backend/features/pessoas/professor/professor_repository.dart';
import 'package:grazifit_backend/features/vinculos/vinculo_repository.dart';
import 'package:grazifit_backend/shared/erros/tradutor_erro_banco.dart';
import 'package:postgres/postgres.dart' as pg;
import 'package:shared/erros/codigo_erro.dart';
import 'package:test/test.dart';

/// Abre so banco cujo nome termina em `_test`. Nenhuma mensagem traz a URL.
GraziDatabase _abrirBancoDeTeste() {
  final url = Platform.environment['TEST_DATABASE_URL'];
  if (url == null || url.isEmpty) {
    throw StateError(
      'TEST_DATABASE_URL nao esta definida no ambiente deste processo.',
    );
  }
  if (!traduzirDatabaseUrl(url).endpoint.database.endsWith('_test')) {
    throw StateError(
      'TEST_DATABASE_URL nao aponta para banco de teste. Nenhuma escrita feita.',
    );
  }
  return GraziDatabase.fromUrl(url);
}

void main() {
  late GraziDatabase db;
  late VinculoRepository repo;
  var bancoValidado = false;
  final marca = 'Vinc${DateTime.now().microsecondsSinceEpoch}';
  final alunos = <int>[];
  final professores = <int>[];
  var serial = 0;

  Future<int> novoAluno(
    String nome, {
    Duration? semAcesso,
    bool ativo = true,
  }) async {
    serial++;
    final aluno = await AlunoRepository(db).create(
      cpf: (86000000000 + serial).toString(),
      senhaHash: 'hash-de-teste',
      nome: '$marca $nome',
      dataNascimento: DateTime(1995, 1, 1),
      telefone: '11900000000',
      email: 'vinculo.$serial.${marca.toLowerCase()}@exemplo.test',
    );
    alunos.add(aluno.idAluno);
    if (semAcesso != null) {
      await db.customStatement(
        "UPDATE aluno SET data_ultimo_acesso = now() - (\$2 || ' seconds')::interval "
        'WHERE id_aluno = \$1',
        [aluno.idAluno, semAcesso.inSeconds.toString()],
      );
    }
    if (!ativo) {
      await AlunoRepository(db).alterarStatus(aluno.idAluno, status: false);
    }
    return aluno.idAluno;
  }

  Future<int> novoProfessor(String nome) async {
    serial++;
    final professor = await ProfessorRepository(db).create(
      cpf: (85000000000 + serial).toString(),
      senhaHash: 'hash-de-teste',
      nome: '$marca $nome',
      telefone: '11900000000',
      email: 'vinculo.prof.$serial.${marca.toLowerCase()}@exemplo.test',
    );
    professores.add(professor.idProfessor);
    return professor.idProfessor;
  }

  setUpAll(() {
    db = _abrirBancoDeTeste();
    bancoValidado = true;
    repo = VinculoRepository(db);
  });

  tearDown(() async {
    if (!bancoValidado) return;
    for (final id in alunos) {
      await db.customStatement(
        'DELETE FROM vinculo_professor_aluno WHERE id_aluno = \$1',
        [id],
      );
      await db.customStatement('DELETE FROM avaliacao WHERE id_aluno = \$1', [
        id,
      ]);
      await db.customStatement('DELETE FROM aluno WHERE id_aluno = \$1', [id]);
    }
    for (final id in professores) {
      await db.customStatement(
        'DELETE FROM professor WHERE id_professor = \$1',
        [id],
      );
    }
    alunos.clear();
    professores.clear();
  });

  tearDownAll(() async {
    if (bancoValidado) await db.close();
  });

  Future<String> hojeSaoPaulo() async =>
      (await db
              .customSelect(
                "SELECT to_char((statement_timestamp() AT TIME ZONE 'America/Sao_Paulo')::date, 'YYYY-MM-DD') AS hoje",
              )
              .getSingle())
          .read<String>('hoje');

  test(
    'segundo vinculo ativo do aluno vira VINCULO_JA_ATIVO no banco',
    () async {
      final ana = await novoProfessor('Ana');
      final bruno = await novoProfessor('Bruno');
      final aluno = await novoAluno('Davi');
      await repo.criar(idProfessor: ana, idAluno: aluno);

      Object? erro;
      try {
        await repo.criar(idProfessor: bruno, idAluno: aluno);
      } catch (e) {
        erro = e is DriftWrappedException ? e.cause : e;
      }
      expect(erro, isA<pg.ServerException>());
      expect(
        traduzirErroBanco(erro! as pg.ServerException),
        CodigoErro.vinculoJaAtivo,
      );
    },
  );

  test(
    'criar grava inicio hoje e encerrar grava status falso e fim hoje',
    () async {
      final ana = await novoProfessor('Ana');
      final aluno = await novoAluno('Davi');
      final hoje = await hojeSaoPaulo();

      final criado = await repo.criar(idProfessor: ana, idAluno: aluno);
      expect(criado.status, isTrue);
      expect(criado.dataInicio, hoje);
      expect(criado.dataFim, isNull);

      final encerrado = await repo.encerrar(criado.idVinculo);
      expect(encerrado!.status, isFalse);
      expect(encerrado.dataFim, hoje);
      expect(await repo.encerrar(criado.idVinculo), isNull);
      expect(await repo.alunoTemVinculoAtivo(aluno), isFalse);
    },
  );

  test('listagem por professor traz so os vinculos dele', () async {
    final ana = await novoProfessor('Ana');
    final bruno = await novoProfessor('Bruno');
    final davi = await novoAluno('Davi');
    final eva = await novoAluno('Eva');
    await repo.criar(idProfessor: ana, idAluno: davi);
    await repo.criar(idProfessor: bruno, idAluno: eva);

    final daAna = await repo.listar(
      idProfessor: ana,
      busca: marca,
      limit: 20,
      offset: 0,
    );
    expect(daAna.total, 1);
    expect(daAna.itens.single.idAluno, davi);
    expect(daAna.itens.single.professorNome, '$marca Ana');

    final todos = await repo.listar(busca: marca, limit: 20, offset: 0);
    expect(todos.total, 2);
  });

  test('ultima avaliacao do item e a data mais recente do aluno', () async {
    final ana = await novoProfessor('Ana');
    final davi = await novoAluno('Davi');
    await repo.criar(idProfessor: ana, idAluno: davi);
    await db.customStatement(
      'INSERT INTO avaliacao (id_aluno, data_avaliacao, peso, altura) '
      "VALUES (\$1, DATE '2026-01-05', 70, 1.75), (\$1, DATE '2026-03-07', 72, 1.75)",
      [davi],
    );

    final pagina = await repo.listar(idProfessor: ana, limit: 20, offset: 0);
    expect(pagina.itens.single.ultimaAvaliacao, '2026-03-07');

    final detalhe = await repo.alunoVinculado(ana, davi);
    expect(detalhe!.ultimaAvaliacao, '2026-03-07');
    expect(detalhe.ultimoPeso, 72);
    expect(detalhe.ultimaAltura, 1.75);
    expect(detalhe.imc, 23.51);
  });

  test(
    'disponiveis exclui vinculados e inativos, em ordem alfabetica',
    () async {
      final ana = await novoProfessor('Ana');
      final vinculado = await novoAluno('Bia');
      await novoAluno('Caio', ativo: false);
      final livreZ = await novoAluno('Zeca');
      final livreA = await novoAluno('Abel');
      final encerrado = await novoAluno('Duda');
      await repo.criar(idProfessor: ana, idAluno: vinculado);
      final antigo = await repo.criar(idProfessor: ana, idAluno: encerrado);
      await repo.encerrar(antigo.idVinculo);

      final pagina = await repo.disponiveis(busca: marca, limit: 20, offset: 0);
      expect(pagina.itens.map((a) => a.idAluno), [livreA, encerrado, livreZ]);
      expect(pagina.total, 3);
    },
  );

  test(
    'inativos: sem acesso ha mais de 30 dias ou nunca, so do professor',
    () async {
      final ana = await novoProfessor('Ana');
      final bruno = await novoProfessor('Bruno');
      final nunca = await novoAluno('Nunca');
      final antigo = await novoAluno(
        'Antigo',
        semAcesso: const Duration(days: 31),
      );
      final recente = await novoAluno(
        'Recente',
        semAcesso: const Duration(days: 29),
      );
      final deOutro = await novoAluno('Outro');
      for (final aluno in [nunca, antigo, recente]) {
        await repo.criar(idProfessor: ana, idAluno: aluno);
      }
      await repo.criar(idProfessor: bruno, idAluno: deOutro);

      final pagina = await repo.inativos(ana, limit: 20, offset: 0);
      expect(pagina.itens.map((a) => a.idAluno), [nunca, antigo]);
      expect(pagina.itens.first.diasSemAcesso, isNull);
      expect(pagina.itens.last.diasSemAcesso, inInclusiveRange(30, 32));
      expect(pagina.total, 2);
    },
  );

  test('detalhe so com vinculo ativo; nome do professor por aluno', () async {
    final ana = await novoProfessor('Ana');
    final bruno = await novoProfessor('Bruno');
    final davi = await novoAluno('Davi');
    final eva = await novoAluno('Eva');
    await db.customStatement(
      "UPDATE aluno SET restricao_medica = 'Asma' WHERE id_aluno = \$1",
      [davi],
    );
    await repo.criar(idProfessor: ana, idAluno: davi);

    final detalhe = await repo.alunoVinculado(ana, davi);
    expect(detalhe!.restricaoMedica, 'Asma');
    expect(detalhe.ultimaAvaliacao, isNull);
    expect(await repo.alunoVinculado(bruno, davi), isNull);
    expect(await repo.professorTemVinculoAtivo(ana, davi), isTrue);
    expect(await repo.professorTemVinculoAtivo(bruno, davi), isFalse);

    expect(await repo.professorAtivoPorAluno([davi, eva]), {
      davi: '$marca Ana',
    });
  });

  test('busca trata % e _ como texto', () async {
    await novoAluno('Abel');
    final pagina = await repo.disponiveis(
      busca: '$marca%',
      limit: 20,
      offset: 0,
    );
    expect(pagina.total, 0);
    expect(VinculoRepository.padraoBusca(r'a%b_c\'), r'%a\%b\_c\\%');
  });

  test('conexao aponta para banco de teste', () async {
    final nome = await db
        .customSelect('SELECT current_database() AS nome')
        .getSingle();
    expect(nome.read<String>('nome'), endsWith('_test'));
  });
}
