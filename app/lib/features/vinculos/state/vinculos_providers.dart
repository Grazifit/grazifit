import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/dtos/vinculo_dto.dart';

import '../../../core/data/repositorios.dart';
import '../../../core/network/api_client.dart';
import '../../aulas/data/aula_avulsa_admin_data.dart';
import '../../pessoas/data/usuarios_admin_data.dart';
import '../data/vinculos_repository.dart';

final vinculosRepositoryProvider = Provider<VinculosRepository>(
  (ref) => VinculosRepositoryHttp(ref.watch(apiClientProvider)),
);

/// Alunos com vínculo ativo do professor logado, filtrados pela busca.
final meusAlunosProvider = FutureProvider.autoDispose
    .family<List<VinculoDto>, String>(
      (ref, busca) =>
          ref.watch(vinculosRepositoryProvider).listarMeusAlunos(busca: busca),
    );

final alunosInativosProvider =
    FutureProvider.autoDispose<List<AlunoInativoDto>>(
      (ref) => ref.watch(vinculosRepositoryProvider).listarInativos(),
    );

/// Detalhe do aluno vinculado. Também é a fonte do nome nas telas filhas
/// (treinos, histórico, avaliação, montar treino).
final alunoDetalheProvider = FutureProvider.autoDispose
    .family<AlunoVinculadoDto, int>(
      (ref, id) => ref.watch(vinculosRepositoryProvider).detalhe(id),
    );

/// Filtro da lista do admin: situação, busca e página (começa em 1).
typedef ConsultaVinculosAdmin = ({
  StatusVinculo status,
  String busca,
  int pagina,
});

final vinculosAdminProvider = FutureProvider.autoDispose
    .family<PaginaVinculos<VinculoDto>, ConsultaVinculosAdmin>(
      (ref, c) => ref
          .watch(vinculosRepositoryProvider)
          .listar(
            status: c.status,
            busca: c.busca,
            limit: tamanhoPaginaUsuariosAdmin,
            offset: (c.pagina - 1) * tamanhoPaginaUsuariosAdmin,
          ),
    );

/// Alunos sem vínculo ativo, primeira página da busca.
final alunosDisponiveisProvider = FutureProvider.autoDispose
    .family<PaginaVinculos<AlunoDisponivelDto>, String>(
      (ref, busca) =>
          ref.watch(vinculosRepositoryProvider).disponiveis(busca: busca),
    );

/// Professores ativos (`GET /professor?status=ativo`) para o novo vínculo.
final professoresAtivosVinculoProvider =
    FutureProvider.autoDispose<List<ProfessorAulaAvulsaOpcao>>(
      (ref) => Repositorios.admin.buscarProfessoresAtivos(),
    );
