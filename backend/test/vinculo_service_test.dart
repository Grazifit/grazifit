import 'package:grazifit_backend/features/vinculos/vinculo_exception.dart';
import 'package:grazifit_backend/features/vinculos/vinculo_service.dart';
import 'package:grazifit_backend/shared/autorizacao/identidade.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:test/test.dart';

import 'vinculo_fakes.dart';

void main() {
  late VinculoRepositoryFalso repo;
  late VinculoService service;
  const ana = Identidade(id: 10, papel: Papel.professor);
  const admin = Identidade(id: 1, papel: Papel.admin);

  setUp(() {
    repo = VinculoRepositoryFalso();
    repo.professores
      ..[10] = (nome: 'Ana', ativo: true)
      ..[11] = (nome: 'Bruno', ativo: true);
    repo.alunos
      ..[1] = AlunoFalso('Davi')
      ..[2] = AlunoFalso('Eva')
      ..[3] = AlunoFalso('Fabio');
    repo.vinculos.addAll([
      VinculoFalso(1, 10, 1),
      VinculoFalso(2, 10, 2, ativo: false),
      VinculoFalso(3, 11, 3),
    ]);
    service = VinculoService(repo);
  });

  group('escopo professor-aluno', () {
    test('verdadeiro so com vinculo ativo entre os dois', () async {
      expect(await service.professorTemVinculoAtivo(10, 1), isTrue);
      expect(await service.professorTemVinculoAtivo(10, 2), isFalse);
      expect(await service.professorTemVinculoAtivo(10, 3), isFalse);
      expect(await service.professorTemVinculoAtivo(11, 3), isTrue);
    });

    test('ids nao positivos respondem falso sem consultar', () async {
      expect(await service.professorTemVinculoAtivo(0, 1), isFalse);
      expect(await service.professorTemVinculoAtivo(10, -1), isFalse);
    });
  });

  test('listagem do professor usa o id do token, nunca outro', () async {
    await service.listar(ana);
    expect(repo.professorPedidoNaListagem, 10);
    await service.listar(admin);
    expect(repo.professorPedidoNaListagem, isNull);
  });

  test('busca em branco nao filtra e longa demais e recusada', () async {
    expect((await service.listar(admin, busca: '   ')).total, 3);
    expect(
      () => service.listar(admin, busca: 'x' * 151),
      throwsA(isA<VinculoException>().having((e) => e.campo, 'campo', 'busca')),
    );
  });

  test('professor nao cria vinculo em nome de outro professor', () {
    expect(
      () => service.criar(ana, idAluno: 2, idProfessor: 11),
      throwsA(
        isA<VinculoException>()
            .having((e) => e.codigo, 'codigo', CodigoErro.campoInvalido)
            .having((e) => e.campo, 'campo', 'id_professor'),
      ),
    );
  });

  test('segundo vinculo ativo e recusado antes de gravar', () async {
    await expectLater(
      service.criar(admin, idAluno: 1, idProfessor: 11),
      throwsA(
        isA<VinculoException>().having(
          (e) => e.codigo,
          'codigo',
          CodigoErro.vinculoJaAtivo,
        ),
      ),
    );
    expect(repo.escritas, 0);
  });

  test('so admin encerra', () async {
    await expectLater(service.encerrar(ana, 1), throwsA(isA<AcessoNegado>()));
    expect(repo.escritas, 0);
    expect((await service.encerrar(admin, 1)).status, isFalse);
  });

  test('aluno nao lista, nao cria e nao ve disponiveis', () {
    const aluno = Identidade(id: 1, papel: Papel.aluno);
    expect(() => service.listar(aluno), throwsA(isA<AcessoNegado>()));
    expect(
      () => service.criar(aluno, idAluno: 2),
      throwsA(isA<AcessoNegado>()),
    );
    expect(() => service.disponiveis(aluno), throwsA(isA<AcessoNegado>()));
    expect(() => service.inativos(aluno), throwsA(isA<AcessoNegado>()));
  });
}
