import 'dart:convert';

import 'package:grazifit_backend/database/database.dart';
import 'package:grazifit_backend/features/auth/criptografia.dart';
import 'package:grazifit_backend/features/pessoas/admin/admin_repository.dart';
import 'package:grazifit_backend/features/pessoas/admin/admin_service.dart';
import 'package:grazifit_backend/shared/erros/admin_exceptions.dart';
import 'package:grazifit_backend/shared/autorizacao/identidade.dart';
import 'package:test/test.dart';

class _AdminRepositoryFalso implements AdminRepository {
  AdminData? registro;

  @override
  Future<AdminData> create({
    required String cpf,
    required String nome,
    required String email,
    required String senhaHash,
    String? telefone,
  }) async {
    return registro = AdminData(
      idAdmin: 1,
      cpf: cpf,
      senhaHash: senhaHash,
      nome: nome,
      email: email,
      telefone: telefone,
    );
  }

  @override
  Future<AdminData?> buscarPorId(int idAdmin) async => registro;

  @override
  Future<AdminData> atualizar({
    required int idAdmin,
    String? nome,
    String? email,
    String? telefone,
    String? senhaHash,
  }) async {
    final anterior = registro!;
    return registro = AdminData(
      idAdmin: anterior.idAdmin,
      cpf: anterior.cpf,
      senhaHash: senhaHash ?? anterior.senhaHash,
      nome: nome ?? anterior.nome,
      email: email ?? anterior.email,
      telefone: telefone ?? anterior.telefone,
    );
  }

  @override
  Future<void> deletar(int idAdmin) async {}
}

void main() {
  const admin = Identidade(id: 1, papel: Papel.admin);
  const aluno = Identidade(id: 2, papel: Papel.aluno);
  test('criacao e troca de senha do admin usam o mesmo hasher PHC', () async {
    final pepper = base64Encode(List<int>.generate(32, (i) => i));
    final hasher = SenhaHasher(pepperBase64: pepper);
    final repository = _AdminRepositoryFalso();
    final service = AdminService(repository, hasher);

    final criado = await service.criar(
      identidade: admin,
      cpf: '52998224725',
      senha: 'Admin#123',
      nome: 'Admin Teste',
      email: 'admin@exemplo.com',
    );

    expect(criado.senhaHash, startsWith(r'$argon2id$v=19$m=65536,t=3,p=4$'));
    expect(
      hasher.verificar(
        senha: 'Admin#123',
        hashArmazenado: criado.senhaHash,
      ),
      isTrue,
    );

    final atualizado = await service.atualizar(
      identidade: admin,
      idAdmin: criado.idAdmin,
      senha: 'Nova#12345',
    );

    expect(atualizado.senhaHash, isNot(criado.senhaHash));
    expect(
      hasher.verificar(
        senha: 'Nova#12345',
        hashArmazenado: atualizado.senhaHash,
      ),
      isTrue,
    );
  });

  test('aluno nao cria administrador', () async {
    final pepper = base64Encode(List<int>.generate(32, (i) => i));
    final repository = _AdminRepositoryFalso();
    final service = AdminService(repository, SenhaHasher(pepperBase64: pepper));

    await expectLater(
      () => service.criar(
        identidade: aluno,
        cpf: '52998224725',
        senha: 'senhaInicial123',
        nome: 'Admin Teste',
        email: 'admin@exemplo.com',
      ),
      throwsA(isA<AcessoNegado>()),
    );
    expect(repository.registro, isNull);
  });

  group('regra de senha do admin', () {
    const recusadas = {
      'sem letra maiuscula': 'admin#1234',
      'sem caractere especial': 'Admin1234',
      'sete caracteres': 'Admin#1',
      'treze caracteres': 'Admin#123456X',
    };

    for (final caso in recusadas.entries) {
      test('criacao recusa senha ${caso.key}', () async {
        final repository = _AdminRepositoryFalso();
        final service = AdminService(repository, _hasher());

        await expectLater(
          () => service.criar(
            identidade: admin,
            cpf: '52998224725',
            senha: caso.value,
            nome: 'Admin Teste',
            email: 'admin@exemplo.com',
          ),
          throwsA(isA<ValidationException>()),
        );
        expect(repository.registro, isNull);
      });

      test('atualizacao recusa senha ${caso.key} sem trocar o hash', () async {
        final repository = _AdminRepositoryFalso();
        final service = AdminService(repository, _hasher());
        final criado = await service.criar(
          identidade: admin,
          cpf: '52998224725',
          senha: 'Admin#123',
          nome: 'Admin Teste',
          email: 'admin@exemplo.com',
        );

        await expectLater(
          () => service.atualizar(
            identidade: admin,
            idAdmin: criado.idAdmin,
            senha: caso.value,
          ),
          throwsA(isA<ValidationException>()),
        );
        expect(repository.registro!.senhaHash, criado.senhaHash);
      });
    }

    test('senhas de 8 e 12 caracteres com maiuscula e especial passam', () async {
      for (final valida in const ['Admin#12', 'Admin#12345X']) {
        final repository = _AdminRepositoryFalso();
        final service = AdminService(repository, _hasher());
        final criado = await service.criar(
          identidade: admin,
          cpf: '52998224725',
          senha: valida,
          nome: 'Admin Teste',
          email: 'admin@exemplo.com',
        );
        final atualizado = await service.atualizar(
          identidade: admin,
          idAdmin: criado.idAdmin,
          senha: valida,
        );

        expect(atualizado.senhaHash, isNot(criado.senhaHash));
      }
    });
  });

  group('telefone do admin: 10 a 11 digitos', () {
    const aceitos = ['1133334444', '11999998888'];
    const recusados = ['abc', '119999988', '119999988887', ''];

    for (final telefone in aceitos) {
      test('criacao aceita "$telefone"', () async {
        final repository = _AdminRepositoryFalso();
        final service = AdminService(repository, _hasher());

        final criado = await service.criar(
          identidade: admin,
          cpf: '52998224725',
          senha: 'Admin#123',
          nome: 'Admin Teste',
          email: 'admin@exemplo.com',
          telefone: telefone,
        );

        expect(criado.telefone, telefone);
      });

      test('atualizacao aceita "$telefone"', () async {
        final repository = _AdminRepositoryFalso();
        final service = AdminService(repository, _hasher());
        final criado = await service.criar(
          identidade: admin,
          cpf: '52998224725',
          senha: 'Admin#123',
          nome: 'Admin Teste',
          email: 'admin@exemplo.com',
        );

        final atualizado = await service.atualizar(
          identidade: admin,
          idAdmin: criado.idAdmin,
          telefone: telefone,
        );

        expect(atualizado.telefone, telefone);
      });
    }

    for (final telefone in recusados) {
      test('criacao recusa "$telefone" com ValidationException', () async {
        final repository = _AdminRepositoryFalso();
        final service = AdminService(repository, _hasher());

        await expectLater(
          () => service.criar(
            identidade: admin,
            cpf: '52998224725',
            senha: 'Admin#123',
            nome: 'Admin Teste',
            email: 'admin@exemplo.com',
            telefone: telefone,
          ),
          throwsA(isA<ValidationException>()),
        );
        expect(repository.registro, isNull);
      });

      test('atualizacao recusa "$telefone" sem trocar o telefone', () async {
        final repository = _AdminRepositoryFalso();
        final service = AdminService(repository, _hasher());
        final criado = await service.criar(
          identidade: admin,
          cpf: '52998224725',
          senha: 'Admin#123',
          nome: 'Admin Teste',
          email: 'admin@exemplo.com',
        );

        await expectLater(
          () => service.atualizar(
            identidade: admin,
            idAdmin: criado.idAdmin,
            telefone: telefone,
          ),
          throwsA(isA<ValidationException>()),
        );
        expect(repository.registro!.telefone, criado.telefone);
      });
    }
  });
}

SenhaHasher _hasher() =>
    SenhaHasher(pepperBase64: base64Encode(List<int>.generate(32, (i) => i)));
