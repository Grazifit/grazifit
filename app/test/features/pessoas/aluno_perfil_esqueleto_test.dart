// Perfil do aluno: skeleton específico e estabilidade do
// layout ao chegar os dados.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/escala_toque.dart';
import 'package:grazifit_app/core/design_system/tokens/movimento.dart';
import 'package:grazifit_app/features/pessoas/data/perfil_aluno.dart';
import 'package:grazifit_app/features/pessoas/data/perfil_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/tela_perfil_aluno.dart';
import 'package:grazifit_app/features/pessoas/widgets/esqueleto_perfil_aluno.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../helpers/animacoes.dart';

// Nome de uma linha (o skeleton também tem uma linha). Um nome longo que
// quebre em duas linhas desloca o resto em uma linha de texto.
const _perfil = PerfilAluno(
  nome: 'Ana Ramos',
  desde: '12/03/2025',
  email: 'ana.ramos@exemplo.com',
  telefone: '11987650200',
  cpf: '98700001260',
  nascimento: '01/01/1965',
);

class _RepoControlado implements PerfilRepository {
  final resposta = Completer<PerfilAluno>();

  @override
  Future<PerfilAluno> buscarPerfil() => resposta.future;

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
  Future<void> sair() async {}
}

void _telaGrande(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Rótulos fixos dos campos e botões: aparecem no skeleton e nos dados.
const _marcos = [
  'E-mail',
  'Telefone',
  'CPF',
  'Nascimento',
  'Informações de saúde',
  'Editar perfil',
  'Sair da conta',
];

Map<String, Rect> _posicoes(WidgetTester tester) => {
  for (final texto in _marcos) texto: tester.getRect(find.text(texto)),
};

void main() {
  testWidgets(
    'carregando mostra o skeleton do perfil, sem círculo nem dado real',
    (tester) async {
      _telaGrande(tester);
      await tester.pumpWidget(
        appDeTeste(
          TelaPerfilAluno(repository: _RepoControlado()),
          semAnimacoes: true,
        ),
      );
      await tester.pump();

      expect(find.byType(EsqueletoPerfilAluno), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is Skeletonizer), findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.bySemanticsLabel('Carregando...'), findsOneWidget);
      expect(find.text(perfilFicticioAluno.nome), findsOneWidget);
      expect(find.text(_perfil.nome), findsNothing);
    },
  );

  testWidgets('ao chegar os dados, nada desloca mais de 8 px', (tester) async {
    _telaGrande(tester);
    final repo = _RepoControlado();
    await tester.pumpWidget(
      appDeTeste(TelaPerfilAluno(repository: repo), semAnimacoes: true),
    );
    await tester.pump();
    final antes = _posicoes(tester);

    repo.resposta.complete(_perfil);
    await tester.pumpAndSettle();

    expect(find.byType(EsqueletoPerfilAluno), findsNothing);
    expect(find.text(_perfil.nome), findsOneWidget);
    final depois = _posicoes(tester);
    for (final texto in _marcos) {
      expect(
        (depois[texto]!.top - antes[texto]!.top).abs(),
        lessThanOrEqualTo(8),
        reason: texto,
      );
    }
  });

  testWidgets('Informações de saúde encolhe ao pressionar, como os outros '
      'itens com toque', (tester) async {
    _telaGrande(tester);
    final repo = _RepoControlado();
    await tester.pumpWidget(appDeTeste(TelaPerfilAluno(repository: repo)));
    repo.resposta.complete(_perfil);
    await tester.pumpAndSettle();

    final saude = find.text('Informações de saúde');
    final escala = find.ancestor(of: saude, matching: find.byType(EscalaToque));
    expect(escala, findsOneWidget);
    expect(tester.widget<EscalaToque>(escala).ativo, isTrue);

    final gesto = await tester.startGesture(tester.getCenter(saude));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(Movimento.toque);
    final animada = find.ancestor(
      of: saude,
      matching: find.byType(AnimatedScale),
    );
    expect(
      tester.widget<AnimatedScale>(animada.first).scale,
      Movimento.escalaPressionado,
    );
    await gesto.up();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(animada.first).scale, 1);
    // O toque continua abrindo a seção.
    expect(find.text('Restrição médica'), findsOneWidget);
  });
}
