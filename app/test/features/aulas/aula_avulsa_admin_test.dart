import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/data/repositorios.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/aulas/data/aula_avulsa_admin_data.dart';
import 'package:grazifit_app/features/aulas/data/aulas_admin_data.dart';
import 'package:grazifit_app/features/aulas/screens/aula_avulsa_admin_screen.dart';
import 'package:grazifit_app/features/inicio/data/admin_repository.dart';
import 'package:grazifit_app/features/inicio/data/inicio_admin_data.dart';
import 'package:grazifit_app/features/exercicios/state/biblioteca_exercicios_admin_state.dart';
import 'package:grazifit_app/features/exercicios/state/exercicio_detalhe_admin_state.dart';
import 'package:grazifit_app/features/exercicios/state/novo_exercicio_admin_form_state.dart';
import 'package:grazifit_app/features/inicio/screens/paginas_admin.dart';
import 'package:grazifit_app/features/pessoas/data/usuarios_admin_data.dart';
import 'package:grazifit_app/features/treinos/state/treino_livre_detalhe_admin_state.dart';
import 'package:grazifit_app/features/treinos/state/treinos_livres_admin_state.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _professores = [
  ProfessorAulaAvulsaOpcao(id: 4, nome: 'Carla Dias'),
  ProfessorAulaAvulsaOpcao(id: 2, nome: 'Diego Reis'),
];

final _agora = DateTime(2026, 11, 18, 10, 0);

void _telaGrande(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

const _brandPrimary = Color(0xFF02594F);
const _brandAccent = Color(0xFFE37747);

ShapeDecoration _decoracaoDoDia(WidgetTester tester, String dia) {
  final ink = tester.widget<Ink>(
    find.ancestor(of: find.text(dia), matching: find.byType(Ink)).first,
  );
  return ink.decoration! as ShapeDecoration;
}

Color? _corDoTexto(WidgetTester tester, String texto) =>
    tester.widget<Text>(find.text(texto).first).style?.color;

Color? _corDoCampo(WidgetTester tester, String texto) => tester
    .widget<Material>(
      find
          .ancestor(of: find.text(texto).first, matching: find.byType(Material))
          .first,
    )
    .color;

Widget _app(Widget home, {Locale locale = const Locale('pt', 'BR')}) =>
    MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('pt', 'BR'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    );

Future<void> _abrirFormulario(
  WidgetTester tester, {
  Future<void> Function(NovaAulaAvulsaAdmin)? onSalvar,
  DateTime? agora,
  Locale locale = const Locale('pt', 'BR'),
}) async {
  _telaGrande(tester);
  await tester.pumpWidget(
    _app(
      AulaAvulsaAdminScreen(
        professores: _professores,
        estadoProfessores: EstadoProfessoresAulaAvulsa.dados,
        onSalvar: onSalvar ?? (_) async {},
        agora: () => agora ?? _agora,
      ),
      locale: locale,
    ),
  );
}

Future<void> _escolherDia(WidgetTester tester, int dia) async {
  await tester.tap(find.text('Selecionar data'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('$dia'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _digitarHora(
  WidgetTester tester,
  String hora,
  String minuto,
) async {
  await tester.tap(find.byIcon(Icons.keyboard_outlined));
  await tester.pumpAndSettle();
  final campos = find.descendant(
    of: find.byType(Dialog),
    matching: find.byType(TextField),
  );
  await tester.enterText(campos.at(0), hora);
  await tester.enterText(campos.at(1), minuto);
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _escolherHorario(
  WidgetTester tester,
  (String, String) inicio,
  (String, String) fim,
) async {
  await tester.tap(find.text('Selecionar horário'));
  await tester.pumpAndSettle();
  await _digitarHora(tester, inicio.$1, inicio.$2);
  await _digitarHora(tester, fim.$1, fim.$2);
}

Future<void> _escolherNoMenu(
  WidgetTester tester,
  String aberto,
  String opcao,
) async {
  await tester.tap(
    find.ancestor(of: find.text(aberto), matching: find.byType(InputDecorator)),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(opcao).last);
  await tester.pumpAndSettle();
}

/// Preenche tudo, exceto o que o teste quiser deixar de fora.
Future<void> _preencher(
  WidgetTester tester, {
  int dia = 20,
  (String, String) inicio = ('07', '30'),
  (String, String) fim = ('08', '15'),
  bool categoria = true,
}) async {
  await _escolherDia(tester, dia);
  await _escolherHorario(tester, inicio, fim);
  await _escolherNoMenu(tester, 'Selecionar professor', 'Carla Dias');
  if (categoria) {
    await _escolherNoMenu(tester, 'Selecionar categoria', 'Pilates');
  }
  await tester.tap(find.text('Experimental'));
  await tester.pump();
  await tester.tap(find.text('+'));
  await tester.tap(find.text('+'));
  await tester.pump();
}

Future<void> _criar(WidgetTester tester) async {
  await tester.tap(find.text('Criar aula'));
  await tester.pumpAndSettle();
}

class _AdminFalso implements AdminRepository {
  final criadas = <NovaAulaAvulsaAdmin>[];
  final diasConsultados = <DateTime>[];
  var chamadasProfessores = 0;

  @override
  Future<List<ProfessorAulaAvulsaOpcao>> buscarProfessoresAtivos() async {
    chamadasProfessores++;
    return _professores;
  }

  @override
  Future<void> criarAula(NovaAulaAvulsaAdmin aula) async => criadas.add(aula);

  @override
  Future<void> atualizarAula(int idAula, NovaAulaAvulsaAdmin aula) =>
      throw UnimplementedError();

  @override
  Future<List<AulaListaAdminData>> buscarAulas(DateTime dia) async {
    diasConsultados.add(dia);
    return [
      for (final (i, a) in criadas.indexed)
        if (DateUtils.isSameDay(a.data, dia))
          AulaListaAdminData(
            id: i + 1,
            horarioInicio: a.horaInicio,
            horarioFim: a.horaFim,
            modalidade: 'Pilates',
            formato: a.tipo.rotulo,
            vagasOcupadas: 0,
            vagasTotais: a.vagasMaxima,
            cancelada: false,
          ),
    ];
  }

  @override
  Future<InicioAdminData> buscarInicio() => throw UnimplementedError();

  @override
  Future<List<TreinoLivreAdminItem>> buscarTreinosLivres() =>
      throw UnimplementedError();

  @override
  Future<TreinoLivreDetalheAdminData> buscarTreinoLivre(int id) =>
      throw UnimplementedError();

  @override
  Future<List<ExercicioBibliotecaAdminItem>> buscarExercicios() =>
      throw UnimplementedError();

  @override
  Future<ExercicioDetalheAdminItem> buscarExercicio(int id) =>
      throw UnimplementedError();

  @override
  Future<void> criarExercicio(NovoExercicioAdminInput dados) =>
      throw UnimplementedError();

  @override
  Future<void> criarTreinoLivre({
    required String nome,
    required String tipo,
    required List<ExercicioDoTreinoLivre> exercicios,
  }) => throw UnimplementedError();

  @override
  Future<UsuariosAdminData> buscarUsuarios({int pagina = 1, bool? ativo}) =>
      throw UnimplementedError();

  @override
  Future<UsuariosAdminData> buscarProfessores({int pagina = 1, bool? ativo}) =>
      throw UnimplementedError();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('formulário de aula avulsa', () {
    testWidgets('mostra os tipos Em grupo, Personal e Experimental', (
      tester,
    ) async {
      await _abrirFormulario(tester);

      expect(find.text('Em grupo'), findsOneWidget);
      expect(find.text('Personal'), findsOneWidget);
      expect(find.text('Experimental'), findsOneWidget);
    });

    testWidgets('categoria oferece as seis categorias do banco', (
      tester,
    ) async {
      await _abrirFormulario(tester);
      await tester.tap(find.text('Selecionar categoria'));
      await tester.pumpAndSettle();

      for (final rotulo in [
        'Musculação',
        'Funcional',
        'Pilates',
        'Crossfit',
        'Dança',
        'Spinning',
      ]) {
        expect(find.text(rotulo), findsWidgets);
      }
    });

    testWidgets('categoria vazia impede envio', (tester) async {
      final enviadas = <NovaAulaAvulsaAdmin>[];
      await _abrirFormulario(tester, onSalvar: (a) async => enviadas.add(a));
      await _preencher(tester, categoria: false);

      await _criar(tester);

      expect(enviadas, isEmpty);
      expect(find.text('Selecione a categoria'), findsOneWidget);
    });

    testWidgets('formulário válido envia os dados escolhidos', (tester) async {
      final enviadas = <NovaAulaAvulsaAdmin>[];
      await _abrirFormulario(tester, onSalvar: (a) async => enviadas.add(a));
      await _preencher(tester);

      await _criar(tester);

      expect(enviadas, hasLength(1));
      final aula = enviadas.single;
      expect(aula.data, DateTime(2026, 11, 20));
      expect(aula.horaInicio, '07:30');
      expect(aula.horaFim, '08:15');
      expect(aula.professorId, 4);
      expect(aula.categoria, 'pilates');
      expect(aula.tipo, TipoAulaAvulsaAdmin.experimental);
      expect(aula.vagasMaxima, 2);
    });

    testWidgets('seletor de data não aceita dia passado', (tester) async {
      await _abrirFormulario(tester);
      await tester.tap(find.text('Selecionar data'));
      await tester.pumpAndSettle();

      final dialogo = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(dialogo.firstDate, DateTime(2026, 11, 18));

      await tester.tap(find.text('17'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('17/11/2026'), findsNothing);
      expect(find.text('18/11/2026'), findsOneWidget);
    });

    testWidgets('fim igual ao início impede envio', (tester) async {
      final enviadas = <NovaAulaAvulsaAdmin>[];
      await _abrirFormulario(tester, onSalvar: (a) async => enviadas.add(a));
      await _preencher(tester, inicio: ('08', '00'), fim: ('08', '00'));

      await _criar(tester);

      expect(enviadas, isEmpty);
      expect(find.text('O fim deve ser depois do início'), findsOneWidget);
    });

    testWidgets('fim antes do início impede envio', (tester) async {
      final enviadas = <NovaAulaAvulsaAdmin>[];
      await _abrirFormulario(tester, onSalvar: (a) async => enviadas.add(a));
      await _preencher(tester, inicio: ('09', '00'), fim: ('08', '00'));

      await _criar(tester);

      expect(enviadas, isEmpty);
      expect(find.text('O fim deve ser depois do início'), findsOneWidget);
    });

    testWidgets('hoje com início já passado impede envio', (tester) async {
      final enviadas = <NovaAulaAvulsaAdmin>[];
      await _abrirFormulario(tester, onSalvar: (a) async => enviadas.add(a));
      await _preencher(
        tester,
        dia: 18,
        inicio: ('09', '59'),
        fim: ('11', '00'),
      );

      await _criar(tester);

      expect(enviadas, isEmpty);
      expect(find.text('O horário de início já passou'), findsOneWidget);
    });

    testWidgets('hoje com início ainda por vir envia', (tester) async {
      final enviadas = <NovaAulaAvulsaAdmin>[];
      await _abrirFormulario(tester, onSalvar: (a) async => enviadas.add(a));
      await _preencher(
        tester,
        dia: 18,
        inicio: ('10', '30'),
        fim: ('11', '30'),
      );

      await _criar(tester);

      expect(enviadas, hasLength(1));
    });

    testWidgets('Personal limita as vagas a 3 e mostra o aviso', (
      tester,
    ) async {
      await _abrirFormulario(tester);
      await tester.tap(find.text('Personal'));
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.text('+'));
      }
      await tester.pump();

      expect(find.text('3'), findsOneWidget);
      expect(find.text('Personal comporta até 3 alunos'), findsOneWidget);
    });

    testWidgets(
      'segundo toque em Criar aula durante o envio não envia de novo',
      (tester) async {
        final envio = Completer<void>();
        var chamadas = 0;
        await _abrirFormulario(
          tester,
          onSalvar: (_) {
            chamadas++;
            return envio.future;
          },
        );
        await _preencher(tester);

        await tester.tap(find.text('Criar aula'));
        await tester.pump();
        await tester.tap(find.text('Criar aula'));
        await tester.pump();

        expect(chamadas, 1);
        envio.complete();
        await tester.pumpAndSettle();
      },
    );

    for (final (codigo, texto) in [
      ('HORARIO_CONFLITANTE', 'Já existe uma aula nesse horário.'),
      ('CAMPO_INVALIDO', 'Confira os dados informados.'),
      ('ACESSO_NEGADO', 'Você não tem permissão para esta ação.'),
    ]) {
      testWidgets(
        'recusa $codigo mostra o texto do código, não o do servidor',
        (tester) async {
          await _abrirFormulario(
            tester,
            onSalvar: (_) async => throw ApiException(
              statusCode: 400,
              codigo: codigo,
              mensagem: 'detalhe tecnico do servidor',
            ),
          );
          await _preencher(tester);

          await _criar(tester);

          expect(find.text(texto), findsOneWidget);
          expect(find.text('detalhe tecnico do servidor'), findsNothing);
          expect(find.text('Criar aula'), findsOneWidget);
        },
      );
    }
  });

  group('seletores com a marca e formato brasileiro', () {
    testWidgets('calendário em português com as cores e a fonte da marca', (
      tester,
    ) async {
      await _abrirFormulario(tester);
      await tester.tap(find.text('Selecionar data'));
      await tester.pumpAndSettle();

      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.textContaining('novembro'), findsWidgets);
      final tema = Theme.of(tester.element(find.byType(DatePickerDialog)));
      expect(tema.colorScheme.primary, _brandPrimary);
      expect(tema.datePickerTheme.headerBackgroundColor, _brandPrimary);
      expect(tema.datePickerTheme.backgroundColor, Colors.white);
      expect(tema.textTheme.bodyMedium?.fontFamily, 'Barlow');

      await tester.tap(find.text('20'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('20/11/2026'), findsOneWidget);
    });

    testWidgets('relógio em 24 h com as cores e a fonte da marca', (
      tester,
    ) async {
      await _abrirFormulario(tester, locale: const Locale('en', 'US'));
      await tester.tap(find.text('Selecionar horário'));
      await tester.pumpAndSettle();

      final dialogo = tester.element(find.byType(TimePickerDialog));
      expect(MediaQuery.of(dialogo).alwaysUse24HourFormat, isTrue);
      expect(find.text('AM'), findsNothing);
      expect(find.text('PM'), findsNothing);
      final tema = Theme.of(dialogo);
      expect(tema.colorScheme.primary, _brandPrimary);
      expect(tema.timePickerTheme.dialHandColor, _brandPrimary);
      expect(tema.textTheme.bodyMedium?.fontFamily, 'Barlow');
    });

    testWidgets(
      'calendário pinta o dia escolhido de verde com número branco e borda laranja',
      (tester) async {
        await _abrirFormulario(tester);
        await tester.tap(find.text('Selecionar data'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('20'));
        await tester.pumpAndSettle();

        final dia = _decoracaoDoDia(tester, '20');
        expect(dia.color, _brandPrimary);
        expect(dia.shape, isA<CircleBorder>());
        final borda = (dia.shape as CircleBorder).side;
        expect(borda.color, _brandAccent);
        expect(borda.width, 2);
        expect(_corDoTexto(tester, '20'), Colors.white);
      },
    );

    testWidgets('calendário mantém a borda laranja quando hoje é o escolhido', (
      tester,
    ) async {
      final agora = DateTime.now();
      await _abrirFormulario(tester, agora: agora);
      await tester.tap(find.text('Selecionar data'));
      await tester.pumpAndSettle();

      final hoje = _decoracaoDoDia(tester, '${agora.day}');
      expect(hoje.color, _brandPrimary);
      expect((hoje.shape as CircleBorder).side.color, _brandAccent);
      expect(_corDoTexto(tester, '${agora.day}'), Colors.white);
    });

    testWidgets(
      'calendário marca hoje não escolhido com contorno e número verdes',
      (tester) async {
        final hoje = DateTime.now();
        // O app começa ontem para o dia escolhido não ser o de hoje.
        await _abrirFormulario(
          tester,
          agora: hoje.subtract(const Duration(days: 1)),
        );
        await tester.tap(find.text('Selecionar data'));
        await tester.pumpAndSettle();
        if (hoje.day == 1) {
          await tester.tap(find.byTooltip('Próximo mês'));
          await tester.pumpAndSettle();
        }

        final dia = _decoracaoDoDia(tester, '${hoje.day}');
        expect(dia.color, Colors.transparent);
        expect((dia.shape as CircleBorder).side.color, _brandPrimary);
        expect(_corDoTexto(tester, '${hoje.day}'), _brandPrimary);
      },
    );

    testWidgets(
      'relógio pinta hora ou minuto selecionado de verde com texto branco',
      (tester) async {
        await _abrirFormulario(tester);
        await tester.tap(find.text('Selecionar horário'));
        await tester.pumpAndSettle();

        expect(_corDoCampo(tester, '10'), _brandPrimary);
        expect(_corDoTexto(tester, '10'), Colors.white);
        expect(_corDoCampo(tester, '00'), Colors.white);
        expect(_corDoTexto(tester, '00'), const Color(0xFF28312F));

        await tester.tap(find.text('00'));
        await tester.pumpAndSettle();
        expect(_corDoCampo(tester, '00'), _brandPrimary);
        expect(_corDoTexto(tester, '00'), Colors.white);
        expect(_corDoCampo(tester, '10'), Colors.white);

        final tema = Theme.of(tester.element(find.byType(TimePickerDialog)))
            .timePickerTheme;
        expect(tema.dialHandColor, _brandPrimary);
      },
    );

    testWidgets(
      'relógio digitado mostra borda laranja só no campo selecionado',
      (tester) async {
        await _abrirFormulario(tester);
        await tester.tap(find.text('Selecionar horário'));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.keyboard_outlined));
        await tester.pumpAndSettle();
        await tester.tap(
          find
              .descendant(
                of: find.byType(TimePickerDialog),
                matching: find.byType(TextField),
              )
              .first,
        );
        await tester.pumpAndSettle();

        final campos = tester
            .widgetList<InputDecorator>(
              find.descendant(
                of: find.byType(TimePickerDialog),
                matching: find.byType(InputDecorator),
              ),
            )
            .toList();
        expect(campos, hasLength(2));
        final focado = campos.singleWhere((c) => c.isFocused);
        final livre = campos.singleWhere((c) => !c.isFocused);
        final borda = focado.decoration.focusedBorder as OutlineInputBorder;
        expect(borda.borderSide.color, _brandAccent);
        expect(borda.borderSide.width, 2);
        expect(focado.decoration.fillColor, _brandPrimary);
        expect(livre.decoration.fillColor, Colors.white);
        expect(
          (livre.decoration.enabledBorder as OutlineInputBorder)
              .borderSide
              .color,
          Colors.transparent,
        );
      },
    );

    testWidgets('campo de horário mostra HH:mm – HH:mm mesmo em 12 h', (
      tester,
    ) async {
      await _abrirFormulario(tester, locale: const Locale('en', 'US'));
      await _escolherHorario(tester, ('19', '00'), ('20', '00'));

      expect(find.text('19:00 – 20:00'), findsOneWidget);
    });
  });

  group('aba Aulas do admin', () {
    late _AdminFalso admin;

    setUp(() {
      admin = _AdminFalso();
      Repositorios.admin = admin;
    });

    Future<void> abrirAba(WidgetTester tester, {ApiClient? api}) async {
      _telaGrande(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            if (api != null) apiClientProvider.overrideWithValue(api),
          ],
          child: _app(const PaginaAulasAdmin()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('atalho Nova aula avulsa abre o formulário com professores '
        'do servidor', (tester) async {
      await abrirAba(tester);

      await tester.tap(find.text('Nova aula avulsa'));
      await tester.pumpAndSettle();

      expect(find.byType(AulaAvulsaAdminScreen), findsOneWidget);
      expect(admin.chamadasProfessores, 1);
      await tester.tap(find.text('Selecionar professor'));
      await tester.pumpAndSettle();
      expect(find.text('Carla Dias'), findsWidgets);
      expect(find.text('Diego Reis'), findsWidgets);
    });

    for (final semPrazo in [false, true]) {
      testWidgets('salva recorrência semanal com semPrazo=$semPrazo', (
        tester,
      ) async {
        final pedidos = <http.Request>[];
        await abrirAba(
          tester,
          api: ApiClient(
            baseUrl: 'https://example.test',
            client: MockClient((pedido) async {
              pedidos.add(pedido);
              return http.Response('{"id_cronograma":1}', 201);
            }),
          ),
        );
        await tester.tap(find.text('Nova aula avulsa'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ativar recorrência'));
        await tester.pumpAndSettle();

        final inicio = DateUtils.addDaysToDate(DateTime.now(), 1);
        await tester.tap(find.text('Selecionar data'));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.byType(TextField),
          ),
          MaterialLocalizations.of(tester.element(find.byType(Dialog)))
              .formatCompactDate(inicio),
        );
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await _escolherHorario(tester, ('07', '30'), ('08', '15'));
        await _escolherNoMenu(tester, 'Selecionar professor', 'Carla Dias');
        await _escolherNoMenu(tester, 'Selecionar categoria', 'Pilates');
        await tester.tap(find.text('+'));
        await tester.pump();

        if (semPrazo) {
          await tester.tap(find.text('Sem data de término'));
          await tester.pumpAndSettle();
        } else {
          await tester.tap(find.text('Selecionar data final'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('OK'));
          await tester.pumpAndSettle();
        }
        await _criar(tester);
        expect(pedidos, isEmpty);

        const dias = [
          'Domingo',
          'Segunda-feira',
          'Terça-feira',
          'Quarta-feira',
          'Quinta-feira',
          'Sexta-feira',
          'Sábado',
        ];
        final primeiraAula = DateUtils.addDaysToDate(inicio, semPrazo ? 1 : 0);
        final diaSemana = primeiraAula.weekday % 7;
        await tester.tap(find.byTooltip(dias[diaSemana]));
        await tester.pumpAndSettle();
        await _criar(tester);

        final pedido = pedidos.single;
        final data = inicio.toIso8601String().substring(0, 10);
        expect(pedido.method, 'POST');
        expect(pedido.url.path, '/cronogramas');
        expect(jsonDecode(pedido.body), {
          'id_professor': 4,
          'categoria': 'pilates',
          'hora_inicio': '07:30',
          'hora_fim': '08:15',
          'vagas_maxima': 1,
          'data_inicio': data,
          'data_fim': semPrazo ? null : data,
          'dias_semana': [diaSemana],
        });
        expect(admin.criadas, isEmpty);
        expect(admin.diasConsultados.last, DateUtils.dateOnly(primeiraAula));
        expect(find.byType(AulaAvulsaAdminScreen), findsNothing);
      });
    }

    testWidgets('criar aula fecha o formulário e mostra a aula no dia dela', (
      tester,
    ) async {
      await abrirAba(tester);
      await tester.tap(find.text('Nova aula avulsa'));
      await tester.pumpAndSettle();

      final amanha = DateUtils.addDaysToDate(
        DateUtils.dateOnly(DateTime.now()),
        1,
      );
      await tester.tap(find.text('Selecionar data'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(TextField),
        ),
        '${amanha.day.toString().padLeft(2, '0')}/'
        '${amanha.month.toString().padLeft(2, '0')}/${amanha.year}',
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await _escolherHorario(tester, ('07', '30'), ('08', '15'));
      await _escolherNoMenu(tester, 'Selecionar professor', 'Carla Dias');
      await _escolherNoMenu(tester, 'Selecionar categoria', 'Pilates');
      await tester.tap(find.text('Em grupo'));
      await tester.pump();
      await tester.tap(find.text('+'));
      await tester.pump();

      await _criar(tester);

      expect(find.byType(AulaAvulsaAdminScreen), findsNothing);
      expect(admin.criadas, hasLength(1));
      expect(admin.diasConsultados.last, amanha);
      expect(find.text('07:30 – 08:15'), findsOneWidget);
    });
  });
}
