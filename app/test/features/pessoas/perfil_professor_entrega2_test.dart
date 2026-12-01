// Perfil do professor: logo no banner verde, "Sair da conta" igual ao do
// aluno (também quando o perfil falha), skeleton com o mesmo layout dos
// dados e sem foco de teclado.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/botao_sair.dart';
import 'package:grazifit_app/core/design_system/components/dialogo_confirmacao.dart';
import 'package:grazifit_app/core/design_system/components/esqueleto_cards.dart';
import 'package:grazifit_app/core/design_system/tokens/cores_provisorias.dart';
import 'package:grazifit_app/core/state/estado_async.dart';
import 'package:grazifit_app/core/theme/app_colors.dart';
import 'package:grazifit_app/features/auth/state/auth_controller.dart';
import 'package:grazifit_app/features/auth/state/auth_state.dart';
import 'package:grazifit_app/features/pessoas/data/professor_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/editar_perfil_professor_screen.dart';
import 'package:grazifit_app/features/pessoas/screens/perfil_professor_screen.dart';
import 'package:grazifit_app/features/pessoas/state/perfil_professor_providers.dart';
import 'package:grazifit_app/features/pessoas/widgets/blocos_perfil.dart';
import 'package:grazifit_app/features/pessoas/widgets/esqueleto_perfil_professor.dart';
import 'package:shared/dtos/auth_dto.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../helpers/animacoes.dart';

/// Sessão de professor que registra as chamadas a `sair()`.
class _AuthFalso extends AuthController {
  int saidas = 0;

  @override
  AuthState build() => AuthState(
    status: AuthStatus.autenticado,
    sessao: LoginResponseDto(
      accessToken: 'token-teste',
      expiresIn: 3600,
      id: 23,
      papel: 'professor',
      nome: 'Carla Nunes',
    ),
  );

  @override
  Future<void> sair() async => saidas++;
}

const _professor = Professor(
  idProfessor: 23,
  nome: 'Carla Nunes',
  email: 'carla@exemplo.com',
  telefone: '11987650200',
  status: true,
  cpf: '98700001260',
  desde: '12/03/2025',
);

final _logo = find.byWidgetPredicate(
  (w) =>
      w is Image &&
      w.image is AssetImage &&
      (w.image as AssetImage).assetName == logoPerfilAsset,
  description: 'Image.asset(logo_perfil.png)',
);

void _tela(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<_AuthFalso> _abrir(
  WidgetTester tester, {
  FutureOr<Professor> Function()? perfil,
  bool navegacaoInferior = true,
}) async {
  _tela(tester);
  final auth = _AuthFalso();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authControllerProvider.overrideWith(() => auth),
        perfilProfessorProvider.overrideWith(
          (ref) => (perfil ?? () => _professor)(),
        ),
      ],
      child: appDeTeste(
        PerfilProfessorScreen(mostrarNavegacaoInferior: navegacaoInferior),
        semAnimacoes: true,
      ),
    ),
  );
  return auth;
}

void main() {
  group('logo no banner verde', () {
    testWidgets('banner verde mostra a logo do perfil à esquerda do nome, sem '
        'o texto GRAZI BRAZ', (tester) async {
      await _abrir(tester);
      await tester.pumpAndSettle();

      final banner = find.byKey(chaveBannerPerfilProfessor);
      expect(banner, findsOneWidget);
      // O banner continua verde (corInstitucional).
      final caixa = tester.widget<Container>(
        find.descendant(of: banner, matching: find.byType(Container)).first,
      );
      expect((caixa.decoration! as BoxDecoration).color, corInstitucional);

      final logo = find.descendant(of: banner, matching: _logo);
      expect(logo, findsOneWidget);
      expect(find.textContaining('GRAZI'), findsNothing);
      expect(find.textContaining('BRAZ'), findsNothing);

      // Arranjo do aluno: logo à esquerda, nome e "desde" à direita.
      final rLogo = tester.getRect(logo);
      final rNome = tester.getRect(find.text('Carla Nunes'));
      final rDesde = tester.getRect(find.text('Professor(a) desde 12/03/2025'));
      expect(rLogo.right, lessThanOrEqualTo(rNome.left));
      expect(rLogo.right, lessThanOrEqualTo(rDesde.left));
      expect(rNome.top, lessThan(rDesde.top));
      // Mesmo tamanho da logo do aluno (proporção 427 x 242).
      expect(rLogo.size, const Size(99, 56));
      expect(tester.takeException(), isNull);
    });
  });

  group('Sair da conta igual ao do aluno', () {
    testWidgets('sem o ícone Sair no topo; botão vermelho abaixo de Editar '
        'perfil', (tester) async {
      await _abrir(tester);
      await tester.pumpAndSettle();

      expect(find.byType(BotaoSair), findsNothing);
      expect(find.byTooltip('Sair'), findsNothing);

      final sair = find.byKey(chaveSairPerfilProfessor);
      expect(sair, findsOneWidget);
      expect(
        find.descendant(of: sair, matching: find.text('Sair da conta')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sair, matching: find.byIcon(Icons.logout)),
        findsOneWidget,
      );
      final icone = tester.widget<Icon>(
        find.descendant(of: sair, matching: find.byIcon(Icons.logout)),
      );
      expect(icone.size, 18);

      final rEditar = tester.getRect(find.byKey(chaveEditarPerfilProfessor));
      final rSair = tester.getRect(sair);
      expect(rSair.top, greaterThan(rEditar.bottom));
      expect(rSair.height, 48);
      expect(rSair.width, rEditar.width);

      final botao = tester.widget<OutlinedButton>(
        find.descendant(
          of: sair,
          matching: find.byWidgetPredicate((w) => w is OutlinedButton),
        ),
      );
      final estilo = botao.style!;
      expect(estilo.foregroundColor!.resolve({}), AppColors.vermelho);
      expect(estilo.side!.resolve({})!.color, AppColors.vermelho);
      expect(
        estilo.shape!.resolve({}),
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      );
      final texto = tester.widget<Text>(find.text('Sair da conta'));
      expect(texto.style!.fontSize, 15);
      expect(texto.style!.fontWeight, FontWeight.w600);
    });

    testWidgets('tocar abre o modal "Sair da conta?"; Voltar não sai e Sair '
        'encerra a sessão', (tester) async {
      final auth = await _abrir(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sair da conta'));
      await tester.pumpAndSettle();
      expect(find.byKey(chaveDialogoConfirmacao), findsOneWidget);
      expect(find.text('Sair da conta?'), findsOneWidget);
      final acao = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Sair'),
      );
      expect(acao.style!.backgroundColor!.resolve({}), corPerigoDialogo);

      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();
      expect(find.byKey(chaveDialogoConfirmacao), findsNothing);
      expect(auth.saidas, 0);

      await tester.tap(find.text('Sair da conta'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Sair'));
      await tester.pumpAndSettle();
      expect(auth.saidas, 1);
    });
  });

  group('skeleton específico do perfil', () {
    testWidgets('carregando mostra banner, cartão e botões em osso, com dados '
        'fictícios', (tester) async {
      final pendente = Completer<Professor>();
      await _abrir(tester, perfil: () => pendente.future);
      await tester.pump();

      final esqueleto = find.byType(EsqueletoPerfilProfessor);
      expect(esqueleto, findsOneWidget);
      expect(find.byType(EsqueletoCards), findsNothing);
      // Zona do `Esqueleto` + o Skeletonizer que transforma o layout em ossos.
      expect(
        find.descendant(
          of: esqueleto,
          matching: find.byWidgetPredicate((w) => w is Skeletonizer),
        ),
        findsNWidgets(2),
      );
      for (final chave in [
        chaveBannerPerfilProfessor,
        chaveDadosPerfilProfessor,
        chaveEditarPerfilProfessor,
        chaveSairPerfilProfessor,
      ]) {
        expect(
          find.descendant(of: esqueleto, matching: find.byKey(chave)),
          findsOneWidget,
        );
      }
      // Só dados fictícios.
      expect(find.text(professorFicticio.nome), findsOneWidget);
      expect(find.text('Carla Nunes'), findsNothing);
      expect(find.bySemanticsLabel('Carregando...'), findsOneWidget);
      expect(tester.takeException(), isNull);

      pendente.complete(_professor);
      await tester.pumpAndSettle();
    });

    testWidgets('ao chegar os dados, nenhum bloco desloca mais de 8 px', (
      tester,
    ) async {
      final pendente = Completer<Professor>();
      await _abrir(tester, perfil: () => pendente.future);
      await tester.pump();
      expect(find.byType(EsqueletoPerfilProfessor), findsOneWidget);

      const chaves = [
        chaveBannerPerfilProfessor,
        chaveDadosPerfilProfessor,
        chaveEditarPerfilProfessor,
        chaveSairPerfilProfessor,
      ];
      final antes = {for (final c in chaves) c: tester.getRect(find.byKey(c))};

      pendente.complete(_professor);
      await tester.pumpAndSettle();
      expect(find.byType(EsqueletoPerfilProfessor), findsNothing);
      expect(find.text('Carla Nunes'), findsOneWidget);

      for (final c in chaves) {
        final depois = tester.getRect(find.byKey(c));
        expect(
          (depois.top - antes[c]!.top).abs(),
          lessThanOrEqualTo(8),
          reason: '$c: topo ${antes[c]!.top} -> ${depois.top}',
        );
        expect(
          (depois.height - antes[c]!.height).abs(),
          lessThanOrEqualTo(8),
          reason: '$c: altura ${antes[c]!.height} -> ${depois.height}',
        );
      }
    });
  });

  group('Sair da conta quando o perfil falha', () {
    testWidgets('erro ao carregar: o botão aparece abaixo da mensagem e '
        'encerra a sessão', (tester) async {
      final auth = await _abrir(
        tester,
        perfil: () => Future<Professor>.error(Exception('falha')),
      );
      await tester.pumpAndSettle();

      final mensagem = find.text(TextosEstado.erro);
      expect(mensagem, findsOneWidget);
      final sair = find.byKey(chaveSairPerfilProfessor);
      expect(sair, findsOneWidget);
      expect(
        find.descendant(of: sair, matching: find.text('Sair da conta')),
        findsOneWidget,
      );
      expect(
        tester.getRect(sair).top,
        greaterThan(tester.getRect(mensagem).bottom),
      );

      await tester.tap(find.text('Sair da conta'));
      await tester.pumpAndSettle();
      expect(find.text('Sair da conta?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Sair'));
      await tester.pumpAndSettle();
      expect(auth.saidas, 1);
    });

    testWidgets('com os dados na tela, só existe um Sair da conta', (
      tester,
    ) async {
      await _abrir(tester);
      await tester.pumpAndSettle();
      expect(find.text('Sair da conta'), findsOneWidget);
    });
  });

  group('Skeleton sem foco de teclado', () {
    testWidgets('Tab e Enter durante o carregamento não acionam os botões '
        'fictícios', (tester) async {
      final pendente = Completer<Professor>();
      // Sem a barra inferior: os únicos alvos de foco seriam os botões do
      // skeleton.
      final auth = await _abrir(
        tester,
        perfil: () => pendente.future,
        navegacaoInferior: false,
      );
      await tester.pump();
      final esqueleto = find.byType(EsqueletoPerfilProfessor);
      expect(esqueleto, findsOneWidget);

      for (var i = 0; i < 8; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final foco = FocusManager.instance.primaryFocus?.context;
        if (foco != null) {
          expect(
            find.descendant(
              of: esqueleto,
              matching: find.byElementPredicate((e) => e == foco),
            ),
            findsNothing,
            reason: 'o foco não pode entrar no skeleton',
          );
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(chaveDialogoConfirmacao), findsNothing);
      expect(find.byType(EditarPerfilProfessorScreen), findsNothing);
      expect(auth.saidas, 0);

      pendente.complete(_professor);
      await tester.pumpAndSettle();
    });
  });
}
