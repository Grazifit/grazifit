import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/core/network/mensagem_erro.dart';
import 'package:grazifit_app/features/agendamentos/screens/chamada_screen.dart';
import 'package:grazifit_app/features/auth/state/auth_controller.dart';
import 'package:grazifit_app/features/auth/state/auth_state.dart';
import 'package:grazifit_app/features/aulas/data/aula_avulsa_admin_data.dart';
import 'package:grazifit_app/features/aulas/data/aulas_admin_data.dart';
import 'package:grazifit_app/features/aulas/data/aulas_professor_repository.dart';
import 'package:grazifit_app/features/aulas/screens/aula_avulsa_admin_screen.dart';
import 'package:grazifit_app/features/aulas/screens/detalhe_aula_screen.dart';
import 'package:grazifit_app/features/aulas/widgets/cartao_aula.dart';
import 'package:grazifit_app/features/inicio/data/admin_repository.dart';
import 'package:grazifit_app/features/inicio/screens/paginas_admin.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared/dtos/auth_dto.dart';

import 'repositorio_aulas_professor_falso.dart';

class _AuthFalsa extends AuthController {
  @override
  AuthState build() => AuthState(
    status: AuthStatus.autenticado,
    sessao: LoginResponseDto(
      accessToken: 'token-teste',
      expiresIn: 3600,
      id: 1,
      papel: 'admin',
      nome: 'Admin',
    ),
  );
}

class _AdminAulasFalso implements AdminRepository {
  final atualizadas = <(int, NovaAulaAvulsaAdmin)>[];
  ApiException? erroAtualizar;

  @override
  Future<List<AulaListaAdminData>> buscarAulas(DateTime dia) async => const [
    AulaListaAdminData(
      id: 5,
      horarioInicio: '07:00',
      horarioFim: '08:00',
      modalidade: 'Pilates',
      formato: 'Em grupo',
      vagasOcupadas: 2,
      vagasTotais: 8,
      cancelada: false,
    ),
  ];

  @override
  Future<List<ProfessorAulaAvulsaOpcao>> buscarProfessoresAtivos() async =>
      const [
        ProfessorAulaAvulsaOpcao(id: 4, nome: 'Carla Dias'),
        ProfessorAulaAvulsaOpcao(id: 2, nome: 'Diego Reis'),
      ];

  @override
  Future<void> atualizarAula(int idAula, NovaAulaAvulsaAdmin aula) async {
    if (erroAtualizar != null) throw erroAtualizar!;
    atualizadas.add((idAula, aula));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Aula 5 de Carla Dias (id 4), 07:00 – 08:00, Pilates, em grupo, 8 vagas.
AulaProfessor _aula({bool cancelada = false}) => AulaProfessor(
  idAula: 5,
  horario: '07:00 - 08:00',
  modalidade: 'Pilates',
  tipo: 'Em grupo',
  professor: 'Carla Dias',
  vagasOcupadas: 2,
  vagasTotais: 8,
  status: cancelada ? StatusAula.cancelada : StatusAula.normal,
  idProfessor: 4,
  codigoCategoria: 'pilates',
  codigoTipo: 'coletiva',
  horaInicio: '07:00',
  horaFim: '08:00',
);

AulaProfessorDetalhe _detalhe({
  bool cancelada = false,
  int alunos = 2,
}) => AulaProfessorDetalhe(
  aula: _aula(cancelada: cancelada),
  // Data futura: no dia da aula o formulário recusa horário já passado.
  data: '2030-06-10',
  alunos: [
    for (var i = 0; i < alunos; i++)
      AlunoNaAula(
        idAgendamento: 10 + i,
        idAluno: 100 + i,
        nome: 'Aluno ${i + 1}',
        status: 'agendado',
      ),
  ],
  totalAlunos: alunos,
);

void main() {
  late RepositorioAulasFalso repo;
  late _AdminAulasFalso admin;

  setUp(() {
    repo = RepositorioAulasFalso();
    admin = _AdminAulasFalso();
    Repositorios.aulasProfessor = repo;
    Repositorios.admin = admin;
  });

  void telaGrande(WidgetTester tester) {
    tester.view.physicalSize = const Size(430, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> abrirDetalhe(WidgetTester tester, {bool cancelada = false, int alunos = 2}) async {
    telaGrande(tester);
    repo.aulaDetalhe = _detalhe(cancelada: cancelada, alunos: alunos);
    await tester.pumpWidget(ProviderScope(
      overrides: [authControllerProvider.overrideWith(() => _AuthFalsa())],
      child: MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR'), Locale('en', 'US')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const PaginaAulasAdmin(),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('07:00 – 08:00'));
    await tester.pumpAndSettle();
  }

  Finder botao(Type tipo, String texto) =>
      find.ancestor(of: find.text(texto), matching: find.byType(tipo));

  group('aba Aulas do admin', () {
    testWidgets('tocar numa aula abre o detalhe com os alunos agendados', (tester) async {
      await abrirDetalhe(tester);

      expect(find.byType(DetalheAulaScreen), findsOneWidget);
      expect(find.text('Alunos agendados (2)'), findsOneWidget);
      expect(find.text('Aluno 1'), findsOneWidget);
    });

    testWidgets('admin vê Fazer chamada, Editar e Cancelar esta aula', (tester) async {
      await abrirDetalhe(tester);

      expect(find.text('Fazer chamada'), findsOneWidget);
      expect(find.text('Editar'), findsOneWidget);
      expect(find.text('Cancelar esta aula'), findsOneWidget);
    });

    testWidgets('Fazer chamada abre a chamada da aula', (tester) async {
      await abrirDetalhe(tester);
      // Toca no centro do botão.
      await tester.tapAt(tester.getCenter(find.text('Fazer chamada')));
      await tester.pumpAndSettle();
      expect(find.byType(ChamadaScreen), findsOneWidget);
    });
  });

  group('cancelar pelo admin', () {
    testWidgets('confirmar chama POST cancelar e mostra a aula cancelada', (tester) async {
      await abrirDetalhe(tester);
      await tester.tap(find.text('Cancelar esta aula'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar aula'));
      await tester.pumpAndSettle();

      expect(repo.chamadas, contains('cancelar'));
      expect(find.textContaining('Aula cancelada'), findsWidgets);
      expect(find.text('Cancelar esta aula'), findsNothing);
    });

    testWidgets('AULA_INATIVA mostra o texto do código e não fecha', (tester) async {
      await abrirDetalhe(tester);
      repo.erroCancelar = const ApiException(statusCode: 409, codigo: 'AULA_INATIVA');
      await tester.tap(find.text('Cancelar esta aula'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar aula'));
      await tester.pumpAndSettle();

      expect(find.text('Esta aula foi cancelada.'), findsOneWidget);
      expect(find.byType(DetalheAulaScreen), findsOneWidget);
      expect(find.text('Cancelar esta aula'), findsOneWidget);
    });

    testWidgets('REGISTRO_EM_USO mostra o texto do código', (tester) async {
      await abrirDetalhe(tester);
      repo.erroCancelar = const ApiException(statusCode: 409, codigo: 'REGISTRO_EM_USO');
      await tester.tap(find.text('Cancelar esta aula'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar aula'));
      await tester.pumpAndSettle();

      expect(
        find.text('Este registro está em uso e não pode ser removido.'),
        findsOneWidget,
      );
      expect(find.byType(DetalheAulaScreen), findsOneWidget);
    });

    testWidgets('erro de rede mostra a mensagem geral e mantém o detalhe', (tester) async {
      await abrirDetalhe(tester);
      repo.erroCancelar = const ApiException(codigo: 'REDE');
      await tester.tap(find.text('Cancelar esta aula'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar aula'));
      await tester.pumpAndSettle();

      expect(find.text(mensagemErroGeral), findsOneWidget);
      expect(find.byType(DetalheAulaScreen), findsOneWidget);
    });

    testWidgets('aula cancelada desabilita Editar e Fazer chamada', (tester) async {
      await abrirDetalhe(tester, cancelada: true);

      expect(tester.widget<OutlinedButton>(botao(OutlinedButton, 'Editar')).onPressed, isNull);
      expect(tester.widget<ElevatedButton>(botao(ElevatedButton, 'Fazer chamada')).onPressed, isNull);
      expect(find.text('Cancelar esta aula'), findsNothing);
    });
  });

  group('editar pelo admin', () {
    testWidgets('edita a regra do cronograma pelo formulário da aula', (tester) async {
      telaGrande(tester);
      final requisicoes = <http.Request>[];
      final api = ApiClient(baseUrl: 'https://example.test', client: MockClient((pedido) async {
        requisicoes.add(pedido);
        return http.Response(jsonEncode({
          'id_professor': 4, 'categoria': 'pilates',
          'data_inicio': '2026-01-01', 'data_fim': '2030-07-01',
          'hora_inicio': '09:00', 'hora_fim': '10:00',
          'vagas_maxima': 12, 'dias_semana': [1],
        }), 200);
      }));
      final aula = AulaProfessor.fromJson({
        'id_aula': 5, 'id_cronograma': 23, 'id_professor': 4, 'data': '2030-06-10',
        'hora_inicio': '07:00', 'hora_fim': '08:00', 'categoria': 'pilates',
        'tipo': 'coletiva', 'professor': 'Carla Dias', 'status': true,
        'vagas_ocupadas': 2, 'vagas_maxima': 8,
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: MaterialApp(home: PaginaEditarAulaAdmin(detalhe: AulaProfessorDetalhe(
          aula: aula, data: '2030-06-10', alunos: const [], totalAlunos: 2,
        ))),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar cronograma'));
      await tester.pumpAndSettle();

      expect(find.text('09:00 – 10:00'), findsOneWidget);
      expect(find.text('01/07/2030'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      await tester.tap(find.byTooltip('Quarta-feira'));
      await tester.tap(find.text('Sem data de término'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar cronograma'));
      await tester.pumpAndSettle();

      expect(requisicoes.map((r) => '${r.method} ${r.url.path}'), [
        'GET /cronogramas/23', 'PATCH /cronogramas/23',
      ]);
      expect(jsonDecode(requisicoes.last.body), {
        'hora_inicio': '09:00', 'hora_fim': '10:00', 'vagas_maxima': 12,
        'data_fim': null, 'dias_semana': [1, 3],
      });
      expect(admin.atualizadas, isEmpty);
      expect(find.text('Editar aula'), findsOneWidget);
    });

    testWidgets('Editar abre o formulário preenchido com a aula', (tester) async {
      await abrirDetalhe(tester);
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();

      expect(find.byType(AulaAvulsaAdminScreen), findsOneWidget);
      expect(find.text('Editar aula'), findsOneWidget);
      expect(find.text('10/06/2030'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);
      expect(find.text('Editar cronograma'), findsNothing);
    });

    testWidgets('salvar envia PATCH da aula e volta ao detalhe', (tester) async {
      await abrirDetalhe(tester);
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect(admin.atualizadas, hasLength(1));
      final (id, nova) = admin.atualizadas.single;
      expect(id, 5);
      expect(nova.professorId, 4);
      expect(nova.categoria, 'pilates');
      expect(nova.vagasMaxima, 8);
      expect(nova.data, DateTime(2030, 6, 10));
      expect(find.byType(AulaAvulsaAdminScreen), findsNothing);
      expect(find.byType(DetalheAulaScreen), findsOneWidget);
    });

    testWidgets('REGISTRO_EM_USO mostra o texto e mantém o formulário', (tester) async {
      await abrirDetalhe(tester);
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      admin.erroAtualizar = const ApiException(statusCode: 409, codigo: 'REGISTRO_EM_USO');
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Com alunos agendados'), findsOneWidget);
      expect(find.byType(AulaAvulsaAdminScreen), findsOneWidget);
    });

    testWidgets('AULA_CATEGORIA_DIVERGENTE mostra o texto do código', (tester) async {
      await abrirDetalhe(tester);
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      admin.erroAtualizar = const ApiException(
        statusCode: 409,
        codigo: 'AULA_CATEGORIA_DIVERGENTE',
      );
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect(find.text('A categoria não confere com a aula.'), findsOneWidget);
      expect(find.byType(AulaAvulsaAdminScreen), findsOneWidget);
    });

    testWidgets('com alunos agendados, data não abre o seletor', (tester) async {
      await abrirDetalhe(tester);
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('10/06/2030'));
      await tester.pumpAndSettle();

      expect(find.byType(DatePickerDialog), findsNothing);
    });

    testWidgets('sem alunos agendados, data continua editável', (tester) async {
      await abrirDetalhe(tester, alunos: 0);
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('10/06/2030'));
      await tester.pumpAndSettle();

      expect(find.byType(DatePickerDialog), findsOneWidget);
    });

    testWidgets('erro de rede ao salvar mostra a mensagem geral e não fecha', (tester) async {
      await abrirDetalhe(tester);
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      admin.erroAtualizar = const ApiException(codigo: 'REDE');
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect(find.text(mensagemErroGeral), findsOneWidget);
      expect(find.byType(AulaAvulsaAdminScreen), findsOneWidget);
    });

    testWidgets('erro de servidor ao salvar mostra a mensagem do código e não fecha', (tester) async {
      await abrirDetalhe(tester);
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      admin.erroAtualizar = const ApiException(statusCode: 500, codigo: 'ERRO_INTERNO');
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect(find.text(mensagemErroGeral), findsOneWidget);
      expect(find.byType(AulaAvulsaAdminScreen), findsOneWidget);
    });
  });
}
