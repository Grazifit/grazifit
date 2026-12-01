// Início do admin: skeleton específico, estabilidade do
// layout, cascata dos cards e escala de toque.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/entrada_cascata.dart';
import 'package:grazifit_app/core/design_system/components/escala_toque.dart';
import 'package:grazifit_app/core/design_system/tokens/movimento.dart';
import 'package:grazifit_app/features/inicio/data/inicio_admin_data.dart';
import 'package:grazifit_app/features/inicio/screens/tela_inicio_admin.dart';
import 'package:grazifit_app/features/inicio/widgets/esqueleto_inicio_admin.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../helpers/animacoes.dart';

AulaAdminData _aula(String inicio) => AulaAdminData(
  horarioInicio: inicio,
  horarioFim: '09:00',
  modalidade: 'Musculação',
  formato: 'Em grupo',
  professor: 'Carla Souza',
  vagasOcupadas: 4,
  vagasTotais: 10,
);

final _dados = InicioAdminData(
  dataLegivel: 'Domingo, 29 de novembro',
  aulasHoje: 3,
  ocupacaoPercentual: 40,
  pessoasInativas: 2,
  aulas: [_aula('07:00'), _aula('08:00'), _aula('09:00')],
);

void _telaGrande(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

List<Rect> _retangulos(Finder finder) => [
  for (final e in finder.evaluate())
    (e.renderObject! as RenderBox).localToGlobal(Offset.zero) &
        (e.renderObject! as RenderBox).size,
];

/// Marcos fixos do painel (aparecem no skeleton e nos dados).
const _marcos = ['Hoje', 'Aulas hoje', 'Ocupação', 'Inativos', 'Aulas de hoje'];

void main() {
  testWidgets(
    'carregando mostra o skeleton do painel, sem círculo nem dado real',
    (tester) async {
      _telaGrande(tester);
      await tester.pumpWidget(
        appDeTeste(
          const TelaInicioAdmin(estado: EstadoInicioAdmin.carregando),
          semAnimacoes: true,
        ),
      );

      expect(find.byType(EsqueletoInicioAdmin), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is Skeletonizer), findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(
        find.bySemanticsLabel('Carregando informações do dia'),
        findsOneWidget,
      );
      expect(find.text(inicioAdminFicticio.dataLegivel), findsOneWidget);
      // Cards do skeleton não têm ação nem escala.
      final escalas = tester.widgetList<EscalaToque>(find.byType(EscalaToque));
      expect(escalas, hasLength(inicioAdminFicticio.aulas.length));
      for (final escala in escalas) {
        expect(escala.ativo, isFalse);
      }
    },
  );

  testWidgets('ao chegar os dados, nenhum card desloca mais de 8 px', (
    tester,
  ) async {
    _telaGrande(tester);
    Widget tela(EstadoInicioAdmin estado) => appDeTeste(
      TelaInicioAdmin(
        estado: estado,
        dados: estado == EstadoInicioAdmin.dados
            ? _dados
            : InicioAdminData.vazio,
        onAbrirAula: (_) {},
      ),
      semAnimacoes: true,
    );
    await tester.pumpWidget(tela(EstadoInicioAdmin.carregando));
    final cardsAntes = _retangulos(find.byType(EscalaToque));
    final marcosAntes = [for (final m in _marcos) tester.getRect(find.text(m))];

    await tester.pumpWidget(tela(EstadoInicioAdmin.dados));
    await tester.pumpAndSettle();

    expect(find.byType(EsqueletoInicioAdmin), findsNothing);
    final cardsDepois = _retangulos(find.byType(EscalaToque));
    expect(cardsDepois, hasLength(cardsAntes.length));
    for (var i = 0; i < cardsAntes.length; i++) {
      expect(
        (cardsDepois[i].top - cardsAntes[i].top).abs(),
        lessThanOrEqualTo(8),
      );
      expect(
        (cardsDepois[i].height - cardsAntes[i].height).abs(),
        lessThanOrEqualTo(8),
      );
    }
    for (var i = 0; i < _marcos.length; i++) {
      final depois = tester.getRect(find.text(_marcos[i]));
      expect((depois.top - marcosAntes[i].top).abs(), lessThanOrEqualTo(8));
    }
  });

  testWidgets('cards entram em cascata e encolhem ao pressionar', (
    tester,
  ) async {
    _telaGrande(tester);
    AulaAdminData? aberta;
    await tester.pumpWidget(
      appDeTeste(
        TelaInicioAdmin(
          estado: EstadoInicioAdmin.dados,
          dados: _dados,
          onAbrirAula: (a) => aberta = a,
        ),
      ),
    );
    expect(find.byType(EntradaCascata), findsOneWidget);
    expect(find.byType(ItemCascata), findsNWidgets(3));
    await tester.pumpAndSettle();

    final card = find.text('07:00 – 09:00');
    final escala = find.ancestor(
      of: card,
      matching: find.byType(AnimatedScale),
    );
    expect(
      tester
          .widget<EscalaToque>(
            find.ancestor(of: card, matching: find.byType(EscalaToque)),
          )
          .ativo,
      isTrue,
    );
    final gesto = await tester.startGesture(tester.getCenter(card));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(Movimento.toque);
    expect(
      tester.widget<AnimatedScale>(escala).scale,
      Movimento.escalaPressionado,
    );
    await gesto.up();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(escala).scale, 1);
    expect(aberta?.horarioInicio, '07:00');
  });
}
