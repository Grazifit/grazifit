import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/features/pessoas/data/aluno_cadastro.dart';
import 'package:grazifit_app/features/pessoas/data/aluno_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/criar_cadastro_aluno.dart';
import 'package:shared/dtos/aluno_criacao_dto.dart';

const _endereco = {
  'rua': 'Rua das Flores',
  'numero': '100',
  'bairro': 'Centro',
  'cidade': 'Cascavel',
  'uf': 'PR',
  'cep': '85800000',
  'pais': 'Brasil',
};

class _RepositorioFalso implements AlunoRepository {
  @override
  Future<AlunoCadastro> buscar(int idAluno) async => const AlunoCadastro(
    id: 7,
    nome: 'Ana Souza',
    email: 'ana@exemplo.com',
    telefone: '45999990000',
    ativo: true,
    cpf: '52998224725',
    dataNascimento: '1995-03-20',
    endereco: _endereco,
  );

  @override
  Future<int> criar(AlunoCriacaoDto aluno) async => 99;

  // Métodos de ação não são usados nestes testes.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Tela de 430 de largura: o cabeçalho estoura em 360 com a fonte de teste.
/// A caixa de 328 fica centralizada, então x = (430 - 328) / 2.
const _xCentralizado = 51.0;

Future<void> _abrirEdicao(WidgetTester tester) async {
  tester.view.physicalSize = const Size(430, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        alunoRepositoryProvider.overrideWithValue(_RepositorioFalso()),
      ],
      child: const MaterialApp(home: CriarCadastroAlunoScreen(idAluno: 7)),
    ),
  );
  await tester.pumpAndSettle();
}

final _caixa = find.byKey(const ValueKey('dialogo-aluno'));

void main() {
  group('modais de aluno no padrão do Figma (CA-20)', () {
    testWidgets('diálogo de excluir: 328 de largura, x=16, y=258', (
      tester,
    ) async {
      await _abrirEdicao(tester);
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();

      expect(tester.getSize(_caixa).width, 328);
      expect(tester.getTopLeft(_caixa), const Offset(_xCentralizado, 258));
    });

    testWidgets('scrim usa o neutro n900 a 55 por cento', (tester) async {
      await _abrirEdicao(tester);
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();

      final barreira = tester
          .widgetList<ModalBarrier>(find.byType(ModalBarrier))
          .last;
      expect(barreira.color, const Color(0x8C141A19));
    });

    testWidgets('diálogo de redefinir senha segue o mesmo padrão', (
      tester,
    ) async {
      await _abrirEdicao(tester);
      await tester.tap(
        find.descendant(
          of: find.ancestor(
            of: find.text('Redefinir senha'),
            matching: find.byType(Row),
          ),
          matching: find.text('Abrir'),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.getSize(_caixa).width, 328);
      expect(tester.getTopLeft(_caixa), const Offset(_xCentralizado, 258));
    });

    testWidgets('título e texto usam o tamanho do Figma (22 e 16)', (
      tester,
    ) async {
      await _abrirEdicao(tester);
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.text('Excluir o aluno?')).style?.fontSize,
        22,
      );
      final texto = find.textContaining('serão apagados');
      expect(tester.widget<Text>(texto).style?.fontSize, 16);
    });

    testWidgets('botões do diálogo têm 48 de altura', (tester) async {
      await _abrirEdicao(tester);
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.widgetWithText(FilledButton, 'Excluir')).height,
        48,
      );
      expect(
        tester.getSize(find.widgetWithText(TextButton, 'Voltar')).height,
        48,
      );
    });
  });

  group('ação destrutiva (CA-21)', () {
    testWidgets('excluir tem confirmação vermelha e o foco começa em Voltar', (
      tester,
    ) async {
      await _abrirEdicao(tester);
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();

      final confirmar = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Excluir'),
      );
      expect(
        confirmar.style!.backgroundColor!.resolve(const <WidgetState>{}),
        const Color(0xFFB3261E),
      );
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Voltar'))
            .autofocus,
        isTrue,
      );
    });

    testWidgets(
      'redefinir senha não é destrutivo: confirmar fica na cor da marca',
      (tester) async {
        await _abrirEdicao(tester);
        await tester.tap(
          find.descendant(
            of: find.ancestor(
              of: find.text('Redefinir senha'),
              matching: find.byType(Row),
            ),
            matching: find.text('Abrir'),
          ),
        );
        await tester.pumpAndSettle();

        final confirmar = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Redefinir'),
        );
        expect(
          confirmar.style!.backgroundColor!.resolve(const <WidgetState>{}),
          const Color(0xFF02594F),
        );
        expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, 'Voltar'))
              .autofocus,
          isFalse,
        );
      },
    );
  });
}
