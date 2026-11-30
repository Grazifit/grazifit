import 'dart:convert';

import 'package:grazifit_backend/database/database.dart';
import 'package:grazifit_backend/features/auth/criptografia.dart';
import 'package:grazifit_backend/features/pessoas/admin/admin_controller.dart';
import 'package:grazifit_backend/features/pessoas/admin/admin_repository.dart';
import 'package:grazifit_backend/features/pessoas/admin/admin_service.dart';
import 'package:grazifit_backend/shared/autorizacao/identidade.dart';
import 'package:grazifit_backend/shared/middleware/identidade_middleware.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

/// Service falso. Qualquer chamada marca [chamado]: o teste confere que o
/// controller recusou antes de chegar ao service.
class _ServicoFalso implements AdminService {
  bool chamado = false;

  @override
  Future<AdminData> criar({
    required Identidade identidade,
    required String cpf,
    required String senha,
    required String nome,
    required String email,
    String? telefone,
  }) async {
    chamado = true;
    throw StateError('criar nao deveria ser alcancado neste teste');
  }

  @override
  Future<AdminData> buscarPorId(Identidade identidade, int idAdmin) async {
    chamado = true;
    throw StateError('buscarPorId nao deveria ser alcancado neste teste');
  }

  @override
  Future<AdminData> atualizar({
    required Identidade identidade,
    required int idAdmin,
    String? nome,
    String? email,
    String? telefone,
    String? senha,
  }) async {
    chamado = true;
    throw StateError('atualizar nao deveria ser alcancado neste teste');
  }

  @override
  Future<void> deletar(Identidade identidade, int idAdmin) async {
    chamado = true;
  }
}

Future<Response> _requisitar(
  AdminController controller,
  String metodo,
  String caminho, {
  String? corpo,
  Identidade? identidade = const Identidade(id: 1, papel: Papel.admin),
}) => controller.router.call(
  Request(
    metodo,
    Uri.parse('http://localhost$caminho'),
    body: corpo,
    headers: {'Content-Type': 'application/json'},
    context: {chaveIdentidadeContexto: ?identidade},
  ),
);

/// Repositorio falso para o service real. Sem banco.
class _RepositorioFalso implements AdminRepository {
  AdminData? registro;

  @override
  Future<AdminData> create({
    required String cpf,
    required String nome,
    required String email,
    required String senhaHash,
    String? telefone,
  }) async => registro = AdminData(
    idAdmin: 1,
    cpf: cpf,
    senhaHash: senhaHash,
    nome: nome,
    email: email,
    telefone: telefone,
  );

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
  late _ServicoFalso servico;
  late AdminController controller;

  setUp(() {
    servico = _ServicoFalso();
    controller = AdminController(servico);
  });

  group('telefone do admin pela rota', () {
    AdminController controllerComServicoReal() => AdminController(
      AdminService(
        _RepositorioFalso(),
        SenhaHasher(
          pepperBase64: base64Encode(List<int>.generate(32, (i) => i)),
        ),
      ),
    );

    String corpoCom(String telefone) => jsonEncode({
      'cpf': '52998224725',
      'senha': 'Admin#123',
      'nome': 'Admin Teste',
      'email': 'admin@exemplo.com',
      'telefone': telefone,
    });

    for (final telefone in const ['abc', '119999988', '119999988887']) {
      test('POST recusa "$telefone" -> 400 com erro de telefone', () async {
        final resposta = await _requisitar(
          controllerComServicoReal(),
          'POST',
          '/admin',
          corpo: corpoCom(telefone),
        );

        expect(resposta.statusCode, 400);
        final json =
            jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
        expect(json['erro'], 'Telefone inválido.');
      });

      test('PATCH recusa "$telefone" -> 400 com erro de telefone', () async {
        final controller = controllerComServicoReal();
        await _requisitar(controller, 'POST', '/admin', corpo: corpoCom('11999998888'));

        final resposta = await _requisitar(
          controller,
          'PATCH',
          '/admin/1',
          corpo: jsonEncode({'telefone': telefone}),
        );

        expect(resposta.statusCode, 400);
        final json =
            jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
        expect(json['erro'], 'Telefone inválido.');
      });
    }

    for (final telefone in const ['1133334444', '11999998888']) {
      test('POST aceita "$telefone" -> 201', () async {
        final resposta = await _requisitar(
          controllerComServicoReal(),
          'POST',
          '/admin',
          corpo: corpoCom(telefone),
        );

        expect(resposta.statusCode, 201);
      });
    }
  });

  group('papel checado antes do corpo', () {
    const aluno = Identidade(id: 3, papel: Papel.aluno);
    const professor = Identidade(id: 4, papel: Papel.professor);

    for (final (nome, identidade) in const [
      ('aluno', aluno),
      ('professor', professor),
    ]) {
      test('POST de $nome com corpo invalido -> 403 ACESSO_NEGADO', () async {
        final resposta = await _requisitar(
          controller,
          'POST',
          '/admin',
          corpo: '{}',
          identidade: identidade,
        );

        expect(resposta.statusCode, 403);
        final json =
            jsonDecode(await resposta.readAsString()) as Map<String, dynamic>;
        expect(json['codigo'], 'ACESSO_NEGADO');
        expect(servico.chamado, isFalse);
      });

      test('POST de $nome com JSON invalido -> 403 ACESSO_NEGADO', () async {
        final resposta = await _requisitar(
          controller,
          'POST',
          '/admin',
          corpo: 'nao e json',
          identidade: identidade,
        );

        expect(resposta.statusCode, 403);
      });

      test('PATCH de $nome com JSON invalido -> 403 ACESSO_NEGADO', () async {
        final resposta = await _requisitar(
          controller,
          'PATCH',
          '/admin/1',
          corpo: 'nao e json',
          identidade: identidade,
        );

        expect(resposta.statusCode, 403);
        expect(servico.chamado, isFalse);
      });
    }

    test('admin com corpo sem campos obrigatorios segue 400', () async {
      final resposta = await _requisitar(
        controller,
        'POST',
        '/admin',
        corpo: '{}',
      );

      expect(resposta.statusCode, 400);
      expect(servico.chamado, isFalse);
    });

    test('sem identidade -> 401 antes de qualquer outra checagem', () async {
      final resposta = await _requisitar(
        controller,
        'POST',
        '/admin',
        corpo: '{}',
        identidade: null,
      );

      expect(resposta.statusCode, 401);
    });
  });
}
