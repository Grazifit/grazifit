import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/botao_sair.dart';
import 'package:grazifit_app/core/design_system/components/dialogo_confirmacao.dart';
import 'package:grazifit_app/features/auth/state/auth_controller.dart';
import 'package:grazifit_app/features/pessoas/data/perfil_aluno.dart';
import 'package:grazifit_app/features/pessoas/data/perfil_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/tela_perfil_aluno.dart';

class _AuthControllerFalso extends AuthController {
  int chamadasSair = 0;

  @override
  Future<void> sair() async => chamadasSair++;
}

class _PerfilFalso implements PerfilRepository {
  int chamadasSair = 0;

  @override
  Future<PerfilAluno> buscarPerfil() async => const PerfilAluno(
    nome: 'Ana Beatriz Ramos',
    desde: '12/03/2025',
    email: 'ana.ramos@exemplo.com',
    telefone: '11987650200',
    cpf: '98700001260',
    nascimento: '01/01/1965',
  );

  @override
  Future<void> atualizarPerfil({
    required String telefone,
    Map<String, dynamic>? endereco,
    bool removerEndereco = false,
    String? restricaoMedica,
    String? observacaoSaude,
  }) async {}

  @override
  Future<void> atualizarSaude({
    required String restricaoMedica,
    required String observacaoSaude,
  }) async {}

  @override
  Future<void> sair() async => chamadasSair++;
}

void _telaPadrao(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Abre o diálogo por um botão e guarda o resultado em [resultados].
Future<void> _abrir(
  WidgetTester tester,
  List<bool> resultados, {
  String? texto,
  bool destrutivo = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => resultados.add(
              await mostrarDialogoConfirmacao(
                context,
                titulo: 'Excluir item?',
                texto: texto,
                acao: 'Excluir',
                destrutivo: destrutivo,
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

void main() {
  group('mostrarDialogoConfirmacao', () {
    testWidgets('mostra caixa de 328 a 258 do topo com título e texto', (
      tester,
    ) async {
      _telaPadrao(tester);
      await _abrir(tester, [], texto: 'Não dá para desfazer.');

      final caixa = tester.getRect(find.byKey(chaveDialogoConfirmacao));
      expect(caixa.width, 328);
      expect(caixa.left, 16);
      expect(caixa.top, 258);
      expect(find.text('Excluir item?'), findsOneWidget);
      expect(find.text('Não dá para desfazer.'), findsOneWidget);
      expect(find.text('Voltar'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Excluir'), findsOneWidget);
    });

    testWidgets('sem texto mostra só o título e os botões', (tester) async {
      _telaPadrao(tester);
      await _abrir(tester, []);

      final textos = find.descendant(
        of: find.byKey(chaveDialogoConfirmacao),
        matching: find.byType(Text),
      );
      expect(textos, findsNWidgets(3));
    });

    testWidgets('Voltar fecha e devolve false', (tester) async {
      _telaPadrao(tester);
      final resultados = <bool>[];
      await _abrir(tester, resultados);

      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();

      expect(find.byKey(chaveDialogoConfirmacao), findsNothing);
      expect(resultados, [false]);
    });

    testWidgets('toque fora da caixa fecha e devolve false', (tester) async {
      _telaPadrao(tester);
      final resultados = <bool>[];
      await _abrir(tester, resultados);

      await tester.tapAt(const Offset(180, 100));
      await tester.pumpAndSettle();

      expect(find.byKey(chaveDialogoConfirmacao), findsNothing);
      expect(resultados, [false]);
    });

    testWidgets('ação fecha e devolve true', (tester) async {
      _telaPadrao(tester);
      final resultados = <bool>[];
      await _abrir(tester, resultados);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();

      expect(find.byKey(chaveDialogoConfirmacao), findsNothing);
      expect(resultados, [true]);
    });

    testWidgets('variante destrutiva pinta a ação de vermelho', (tester) async {
      _telaPadrao(tester);
      await _abrir(tester, [], destrutivo: true);

      final botao = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Excluir'),
      );
      expect(
        botao.style!.backgroundColor!.resolve(<WidgetState>{}),
        corPerigoDialogo,
      );
      expect(corPerigoDialogo, const Color(0xFFB3261E));
    });
  });

  group('BotaoSair', () {
    Future<_AuthControllerFalso> abrir(WidgetTester tester) async {
      _telaPadrao(tester);
      final auth = _AuthControllerFalso();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authControllerProvider.overrideWith(() => auth)],
          child: const MaterialApp(
            home: Scaffold(body: Center(child: BotaoSair())),
          ),
        ),
      );
      await tester.tap(find.byTooltip('Sair'));
      await tester.pumpAndSettle();
      return auth;
    }

    testWidgets('abre o diálogo do padrão com Sair destrutivo', (tester) async {
      await abrir(tester);

      final caixa = tester.getRect(find.byKey(chaveDialogoConfirmacao));
      expect(caixa.width, 328);
      expect(caixa.top, 258);
      expect(find.text('Sair da conta?'), findsOneWidget);
      expect(find.text('Voltar'), findsOneWidget);
      final sair = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Sair'),
      );
      expect(
        sair.style!.backgroundColor!.resolve(<WidgetState>{}),
        corPerigoDialogo,
      );
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('Voltar não sai', (tester) async {
      final auth = await abrir(tester);

      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();

      expect(find.text('Sair da conta?'), findsNothing);
      expect(auth.chamadasSair, 0);
    });

    testWidgets('toque fora não sai', (tester) async {
      final auth = await abrir(tester);

      await tester.tapAt(const Offset(180, 100));
      await tester.pumpAndSettle();

      expect(find.text('Sair da conta?'), findsNothing);
      expect(auth.chamadasSair, 0);
    });

    testWidgets('Sair chama o logout', (tester) async {
      final auth = await abrir(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Sair'));
      await tester.pumpAndSettle();

      expect(auth.chamadasSair, 1);
    });
  });

  group('Sair do perfil do aluno', () {
    Future<_PerfilFalso> abrir(WidgetTester tester) async {
      _telaPadrao(tester);
      final repo = _PerfilFalso();
      await tester.pumpWidget(
        MaterialApp(home: TelaPerfilAluno(repository: repo)),
      );
      await tester.pumpAndSettle();
      final botao = find.text('Sair da conta');
      await tester.ensureVisible(botao);
      await tester.pumpAndSettle();
      await tester.tap(botao);
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('abre o mesmo diálogo, só com o título', (tester) async {
      await abrir(tester);

      final caixa = tester.getRect(find.byKey(chaveDialogoConfirmacao));
      expect(caixa.width, 328);
      expect(caixa.top, 258);
      expect(find.text('Sair da conta?'), findsOneWidget);
      expect(
        find.textContaining('Você precisará entrar novamente'),
        findsNothing,
      );
      expect(find.widgetWithText(FilledButton, 'Sair'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('Voltar fecha sem sair', (tester) async {
      final repo = await abrir(tester);

      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();

      expect(find.text('Sair da conta?'), findsNothing);
      expect(repo.chamadasSair, 0);
    });
  });
}
