import 'package:shared/dtos/vinculo_dto.dart';
import 'package:shared/erros/codigo_erro.dart';

import '../../shared/autorizacao/identidade.dart';
import 'vinculo_exception.dart';
import 'vinculo_repository.dart';

/// Regras de vinculo e resolvedor de escopo: outras features perguntam aqui
/// se um professor pode agir sobre um aluno.
class VinculoService {
  VinculoService(this._repository);
  final VinculoRepository _repository;

  static const int limitMaximo = 100;
  static const int buscaMaxima = 150;

  /// Operacao de escopo do sistema: vinculo ativo entre os dois.
  Future<bool> professorTemVinculoAtivo(int idProfessor, int idAluno) {
    if (idProfessor <= 0 || idAluno <= 0) return Future.value(false);
    return _repository.professorTemVinculoAtivo(idProfessor, idAluno);
  }

  /// Nome do professor com vinculo ativo, por aluno (leitura para o admin).
  Future<Map<int, String>> professorAtivoPorAluno(List<int> idsAluno) =>
      _repository.professorAtivoPorAluno(idsAluno);

  /// Admin ve todos; professor so os proprios.
  Future<({List<VinculoDto> itens, int total})> listar(
    Identidade identidade, {
    bool? ativo,
    String? busca,
    int limit = 20,
    int offset = 0,
  }) {
    _exigirAdminOuProfessor(identidade);
    _validarPagina(limit, offset);
    return _repository.listar(
      idProfessor: identidade.papel == Papel.professor ? identidade.id : null,
      ativo: ativo,
      busca: _busca(busca),
      limit: limit,
      offset: offset,
    );
  }

  /// Professor cria so para si ([idProfessor] tem de vir nulo); admin
  /// informa o professor.
  Future<VinculoDto> criar(
    Identidade identidade, {
    required int idAluno,
    int? idProfessor,
  }) async {
    _exigirAdminOuProfessor(identidade);
    final int professor;
    if (identidade.papel == Papel.professor) {
      if (idProfessor != null) {
        throw const VinculoException(
          CodigoErro.campoInvalido,
          campo: 'id_professor',
        );
      }
      professor = identidade.id;
    } else {
      if (idProfessor == null) {
        throw const VinculoException(
          CodigoErro.campoObrigatorio,
          campo: 'id_professor',
        );
      }
      professor = idProfessor;
    }
    if (idAluno <= 0) {
      throw const VinculoException(CodigoErro.campoInvalido, campo: 'id_aluno');
    }
    if (professor <= 0) {
      throw const VinculoException(
        CodigoErro.campoInvalido,
        campo: 'id_professor',
      );
    }
    if (await _repository.alunoAtivo(idAluno) != true) {
      throw const VinculoException(
        CodigoErro.registroNaoEncontrado,
        campo: 'id_aluno',
      );
    }
    if (await _repository.professorAtivo(professor) != true) {
      throw const VinculoException(
        CodigoErro.professorNaoEncontrado,
        campo: 'id_professor',
      );
    }
    if (await _repository.alunoTemVinculoAtivo(idAluno)) {
      throw const VinculoException(
        CodigoErro.vinculoJaAtivo,
        campo: 'id_aluno',
      );
    }
    return _repository.criar(idProfessor: professor, idAluno: idAluno);
  }

  /// So admin. Vinculo ja encerrado e conflito de estado (409).
  Future<VinculoDto> encerrar(Identidade identidade, int idVinculo) async {
    exigirAdmin(identidade);
    if (idVinculo <= 0) {
      throw const VinculoException(CodigoErro.campoInvalido, campo: 'id');
    }
    final encerrado = await _repository.encerrar(idVinculo);
    if (encerrado != null) return encerrado;
    if (await _repository.buscarPorId(idVinculo) == null) {
      throw const VinculoException(CodigoErro.registroNaoEncontrado);
    }
    throw const VinculoException(CodigoErro.registroEmUso);
  }

  Future<({List<AlunoDisponivelDto> itens, int total})> disponiveis(
    Identidade identidade, {
    String? busca,
    int limit = 20,
    int offset = 0,
  }) {
    _exigirAdminOuProfessor(identidade);
    _validarPagina(limit, offset);
    return _repository.disponiveis(
      busca: _busca(busca),
      limit: limit,
      offset: offset,
    );
  }

  Future<({List<AlunoInativoDto> itens, int total})> inativos(
    Identidade identidade, {
    int limit = 20,
    int offset = 0,
  }) {
    _exigirProfessor(identidade);
    _validarPagina(limit, offset);
    return _repository.inativos(identidade.id, limit: limit, offset: offset);
  }

  /// So o professor com vinculo ativo; o admin nao ve saude.
  Future<AlunoVinculadoDto> alunoVinculado(
    Identidade identidade,
    int idAluno,
  ) async {
    _exigirProfessor(identidade);
    if (idAluno <= 0) {
      throw const VinculoException(CodigoErro.campoInvalido, campo: 'id');
    }
    final aluno = await _repository.alunoVinculado(identidade.id, idAluno);
    if (aluno == null) throw const AcessoNegado();
    return aluno;
  }

  void _exigirAdminOuProfessor(Identidade identidade) {
    if (identidade.papel != Papel.admin &&
        identidade.papel != Papel.professor) {
      throw const AcessoNegado();
    }
  }

  void _exigirProfessor(Identidade identidade) {
    if (identidade.papel != Papel.professor) throw const AcessoNegado();
  }

  void _validarPagina(int limit, int offset) {
    if (limit < 1 || limit > limitMaximo) {
      throw const VinculoException(CodigoErro.campoInvalido, campo: 'limit');
    }
    if (offset < 0) {
      throw const VinculoException(CodigoErro.campoInvalido, campo: 'offset');
    }
  }

  /// Em branco vira sem filtro.
  String? _busca(String? busca) {
    final texto = busca?.trim();
    if (texto == null || texto.isEmpty) return null;
    if (texto.length > buscaMaxima) {
      throw const VinculoException(CodigoErro.campoInvalido, campo: 'busca');
    }
    return texto;
  }
}
