import 'package:grazifit_backend/features/auth/validacoes.dart';
import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/erros/codigo_erro.dart';

import '../../../database/database.dart' show EnderecoData, ProfessorData;
import '../../../shared/autorizacao/identidade.dart';
import '../../../shared/erros/professor_exception.dart';
import '../../auth/criptografia.dart';
import 'professor_repository.dart';

bool podeAcessarCadastroProfessor(Identidade identidade, int? idProfessor) =>
    identidade.papel == Papel.admin ||
    (identidade.papel == Papel.professor && identidade.id == idProfessor);

class ProfessorService {
  final ProfessorRepository _repository;
  final SenhaHasher _senhaHasher;

  ProfessorService(this._repository, this._senhaHasher);

  Future<ProfessorData> criar({
    required Identidade identidade,
    required String cpf,
    required String senha,
    required String nome,
    required String telefone,
    required String email,
    EnderecoDto? endereco,
  }) async {
    exigirAdmin(identidade);
    final cpfNormalizado = cpf.replaceAll(RegExp(r'[^0-9]'), '');
    final emailNormalizado = email.trim().toLowerCase();

    if (!Validacoes.cpfValido(cpfNormalizado)) {
      throw const ProfessorValidationException(
        CodigoErro.cpfInvalido,
        campo: 'cpf',
      );
    }

    if (!Validacoes.emailValido(emailNormalizado)) {
      throw const ProfessorValidationException(
        CodigoErro.emailInvalido,
        campo: 'email',
      );
    }

    if (await _repository.cpfEmUso(cpfNormalizado)) {
      throw const ProfessorConflictException(CodigoErro.cpfEmUso, campo: 'cpf');
    }

    if (await _repository.emailEmUso(emailNormalizado)) {
      throw const ProfessorConflictException(
        CodigoErro.emailEmUso,
        campo: 'email',
      );
    }

    return _repository.create(
      cpf: cpfNormalizado,
      senhaHash: _senhaHasher.gerarHash(senha),
      nome: nome.trim(),
      telefone: telefone.trim(),
      email: emailNormalizado,
      idAdminCriador: identidade.id,
      endereco: endereco,
    );
  }

  Future<ProfessorData> buscarPorId(
    Identidade identidade,
    int idProfessor,
  ) async {
    if (!podeAcessarCadastroProfessor(identidade, idProfessor)) {
      throw const AcessoNegado();
    }
    final professor = await _repository.buscarPorId(idProfessor);
    if (professor == null) {
      throw const ProfessorNotFoundException();
    }
    return professor;
  }

  /// Professor com o endereco ligado a ele (nulo se nao houver).
  Future<({ProfessorData professor, EnderecoData? endereco})> buscarCadastro(
    Identidade identidade,
    int idProfessor,
  ) async {
    final professor = await buscarPorId(identidade, idProfessor);
    final idEndereco = professor.idEndereco;
    final endereco = idEndereco == null
        ? null
        : await _repository.buscarEndereco(idEndereco);
    return (professor: professor, endereco: endereco);
  }

  /// Grava o hash da nova senha. A senha ja chega validada pelo controller.
  Future<void> redefinirSenha(
    Identidade identidade,
    int idProfessor, {
    required String senha,
  }) async {
    exigirAdmin(identidade);
    final trocou = await _repository.atualizarSenha(
      idProfessor,
      senhaHash: _senhaHasher.gerarHash(senha),
    );
    if (!trocou) {
      throw const ProfessorNotFoundException();
    }
  }

  /// `limit`, `offset` e `ativo` chegam validados pelo controller. Nulo em
  /// `ativo` lista todos; itens e total usam o mesmo filtro.
  Future<({List<ProfessorData> itens, int total})> buscarProfessores(
    Identidade identidade, {
    required int limit,
    required int offset,
    bool? ativo,
  }) async {
    exigirAdmin(identidade);
    final itens = await _repository.buscarProfessores(
      limit: limit,
      offset: offset,
      ativo: ativo,
    );
    final total = await _repository.countProfessores(ativo: ativo);
    return (itens: itens, total: total);
  }

  Future<ProfessorData> atualizar({
    required Identidade identidade,
    required int idProfessor,
    String? nome,
    String? email,
    String? telefone,
    String? senha,
    bool? status,
    EnderecoDto? endereco,
  }) async {
    if (!podeAcessarCadastroProfessor(identidade, idProfessor) ||
        (identidade.papel != Papel.admin &&
            (email != null || senha != null || status != null))) {
      throw const AcessoNegado();
    }
    final emailNormalizado = email?.trim().toLowerCase();

    if (emailNormalizado != null) {
      if (!Validacoes.emailValido(emailNormalizado)) {
        throw const ProfessorValidationException(
          CodigoErro.emailInvalido,
          campo: 'email',
        );
      }

      if (await _repository.emailEmUso(
        emailNormalizado,
        ignorarIdProfessor: idProfessor,
      )) {
        throw const ProfessorConflictException(
          CodigoErro.emailEmUso,
          campo: 'email',
        );
      }
    }

    final atualizado = await _repository.atualizar(
      idProfessor: idProfessor,
      nome: nome?.trim(),
      email: emailNormalizado,
      telefone: telefone?.trim(),
      senhaHash: senha != null ? _senhaHasher.gerarHash(senha) : null,
      status: status,
      endereco: endereco,
    );

    if (atualizado == null) {
      throw const ProfessorNotFoundException();
    }
    return atualizado;
  }

  Future<void> deletar(Identidade identidade, int idProfessor) async {
    exigirAdmin(identidade);
    final removido = await _repository.deletar(idProfessor);
    if (!removido) {
      throw const ProfessorNotFoundException();
    }
  }
}
