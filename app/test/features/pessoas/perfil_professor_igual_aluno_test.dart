// Perfil do professor com a mesma estrutura e estilo do perfil do aluno: só a
// cor do cabeçalho muda (verde) e a logo aparece sem o fundo azul.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/tokens/cores_provisorias.dart';
import 'package:grazifit_app/features/pessoas/data/perfil_aluno.dart';
import 'package:grazifit_app/features/pessoas/data/perfil_repository.dart';
import 'package:grazifit_app/features/pessoas/data/professor_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/perfil_professor_screen.dart';
import 'package:grazifit_app/features/pessoas/screens/tela_perfil_aluno.dart';
import 'package:grazifit_app/features/pessoas/state/perfil_professor_providers.dart';
import 'package:grazifit_app/features/pessoas/widgets/blocos_perfil.dart';

import '../../helpers/animacoes.dart';

const _professor = Professor(
  idProfessor: 23,
  nome: 'Carla Nunes',
  email: 'carla@exemplo.com',
  telefone: '11987650200',
  status: true,
  cpf: '98700001260',
  desde: '12/03/2025',
);

const _aluno = PerfilAluno(
  nome: 'Ana Ramos',
  desde: '12/03/2025',
  // Mesmo tamanho do e-mail do professor: os campos ficam com a mesma altura.
  email: 'ana.r@exemplo.com',
  telefone: '11987650200',
  cpf: '98700001260',
  nascimento: '01/01/1965',
);

class _RepoAluno implements PerfilRepository {
  @override
  Future<PerfilAluno> buscarPerfil() async => _aluno;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _logoPerfil = find.byWidgetPredicate(
  (w) =>
      w is Image &&
      w.image is AssetImage &&
      (w.image as AssetImage).assetName == logoPerfilAsset,
  description: 'Image.asset(logo_perfil.png)',
);

final _marcaComSlogan = find.byWidgetPredicate(
  (w) =>
      w is Image &&
      w.image is AssetImage &&
      (w.image as AssetImage).assetName == 'assets/images/marca.png',
);

const _chaveCaptura = ValueKey('captura');

void _tela(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _abrirProfessor(WidgetTester tester) async {
  _tela(tester);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _chaveCaptura,
      child: ProviderScope(
        overrides: [perfilProfessorProvider.overrideWith((ref) => _professor)],
        child: appDeTeste(const PerfilProfessorScreen(), semAnimacoes: true),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Aplica a matriz de [filtroLogoPerfilSemFundo] a um pixel (0..255).
(int, int) _alfaEBrancoDoFiltro(int r) {
  final alfa = (1.25 * r - 52.5).clamp(0, 255).round();
  return (alfa, 255);
}

void main() {
  group('Cabeçalho do professor', () {
    testWidgets('usa a logo do aluno (sem o slogan), 99 x 56, com o filtro '
        'que tira o fundo azul, sobre o verde institucional', (tester) async {
      await _abrirProfessor(tester);

      final banner = find.byKey(chaveBannerPerfilProfessor);
      final cabecalho = tester.widget<CabecalhoPerfil>(banner);
      expect(cabecalho.cor, corInstitucional);
      expect(cabecalho.logoSemFundo, isTrue);

      expect(_marcaComSlogan, findsNothing);
      final logo = find.descendant(of: banner, matching: _logoPerfil);
      expect(logo, findsOneWidget);
      expect(tester.getRect(logo).size, const Size(99, 56));
      final filtro = tester.widget<ColorFiltered>(
        find.ancestor(of: logo, matching: find.byType(ColorFiltered)),
      );
      expect(filtro.colorFilter, filtroLogoPerfilSemFundo);

      // Logo à esquerda, nome e "desde" à direita (como no aluno).
      final rLogo = tester.getRect(logo);
      expect(
        rLogo.right,
        lessThanOrEqualTo(tester.getRect(find.text('Carla Nunes')).left),
      );
      expect(find.text('Professor(a) desde 12/03/2025'), findsOneWidget);
    });

    testWidgets('o filtro deixa transparente todo o fundo azul da logo e '
        'branco o desenho (pixels do arquivo)', (tester) async {
      final bytes = File(logoPerfilAsset).readAsBytesSync();
      final rgba = await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(bytes);
        final quadro = await codec.getNextFrame();
        final dados = await quadro.image.toByteData();
        return (quadro.image.width, quadro.image.height, dados!);
      });
      final (largura, altura, dados) = rgba!;
      expect((largura, altura), (427, 242));

      var fundo = 0;
      var desenho = 0;
      var fundoVisivel = 0;
      var borda = 0;
      for (var i = 0; i < dados.lengthInBytes; i += 4) {
        final r = dados.getUint8(i);
        final g = dados.getUint8(i + 1);
        final b = dados.getUint8(i + 2);
        final (alfa, _) = _alfaEBrancoDoFiltro(r);
        // Azul sólido do fundo (0x2A327B, com folga de compressão).
        final fundoSolido =
            (r - 0x2A).abs() <= 2 &&
            (g - 0x32).abs() <= 2 &&
            (b - 0x7B).abs() <= 2;
        if (fundoSolido) {
          fundo++;
          if (alfa > 0) fundoVisivel++;
        }
        // Borda suavizada entre o azul e o branco: fica branca com
        // transparência parcial (a cor sai sempre branca pelo filtro).
        if (alfa > 0 && alfa < 248) borda++;
        if (r > 240 && g > 240 && b > 240) {
          desenho++;
          // Branco do desenho: opaco (de 248 a 255).
          expect(alfa, greaterThanOrEqualTo(248));
        }
      }
      // O fundo é a maior parte da imagem e some por inteiro.
      expect(fundo, greaterThan(largura * altura ~/ 2));
      expect(fundoVisivel, 0);
      expect(desenho, greaterThan(1000));
      // A borda suavizada é fina: menos de 3% da imagem.
      expect(borda, lessThan(largura * altura * 3 ~/ 100));
      // Cantos: azul 0x2A327B -> transparente.
      expect(_alfaEBrancoDoFiltro(dados.getUint8(0)).$1, 0);
    });

    testWidgets('na tela, o canto da logo tem a cor do banner, o desenho é '
        'branco e não sobra azul em volta', (tester) async {
      await _abrirProfessor(tester);
      final logo = find.descendant(
        of: find.byKey(chaveBannerPerfilProfessor),
        matching: _logoPerfil,
      );
      // Decodifica a imagem de verdade antes de capturar a tela.
      final elemento = tester.element(logo);
      await tester.runAsync(
        () => precacheImage(const AssetImage(logoPerfilAsset), elemento),
      );
      await tester.pumpAndSettle();

      final rLogo = tester.getRect(logo);
      final imagem = await tester.runAsync(() async {
        final borda = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(_chaveCaptura),
        );
        final img = await borda.toImage();
        return (img.width, await img.toByteData());
      });
      final (largura, dados) = imagem!;
      Color pixel(int x, int y) {
        final i = (y * largura + x) * 4;
        return Color.fromARGB(
          dados!.getUint8(i + 3),
          dados.getUint8(i),
          dados.getUint8(i + 1),
          dados.getUint8(i + 2),
        );
      }

      // Canto superior esquerdo da área da logo = verde do banner.
      final canto = pixel(rLogo.left.round() + 1, rLogo.top.round() + 1);
      expect(canto.toARGB32(), corInstitucional.toARGB32());

      var brancos = 0;
      var azuis = 0;
      for (var y = rLogo.top.ceil(); y < rLogo.bottom.floor(); y++) {
        for (var x = rLogo.left.ceil(); x < rLogo.right.floor(); x++) {
          final c = pixel(x, y);
          final r = (c.r * 255).round();
          final g = (c.g * 255).round();
          final b = (c.b * 255).round();
          if (r > 230 && g > 230 && b > 230) brancos++;
          // Azul da logo (0x2A327B) ou mistura dele: azul bem acima do verde.
          if (b - g > 20) azuis++;
        }
      }
      expect(brancos, greaterThan(100), reason: 'o desenho branco aparece');
      expect(azuis, 0, reason: 'nenhum pixel azulado (halo) sobre o verde');
    });
  });

  group('Mesma estrutura e estilo do perfil do aluno', () {
    testWidgets('fundo, cabeçalho, campos e botões iguais; só a cor do '
        'cabeçalho muda', (tester) async {
      // Aluno.
      _tela(tester);
      await tester.pumpWidget(
        appDeTeste(
          TelaPerfilAluno(
            repository: _RepoAluno(),
            mostrarNavegacaoInferior: false,
          ),
          semAnimacoes: true,
        ),
      );
      await tester.pumpAndSettle();
      final fundoAluno = tester
          .widget<Scaffold>(find.byType(Scaffold))
          .backgroundColor;
      final cabAluno = tester.widget<CabecalhoPerfil>(
        find.byType(CabecalhoPerfil),
      );
      final rCabAluno = tester.getRect(find.byType(CabecalhoPerfil));
      final caixaAluno = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(CabecalhoPerfil),
              matching: find.byType(Container),
            )
            .first,
      );
      final rEmailAluno = tester.getRect(find.byType(CampoPerfil).first);
      final rEditarAluno = tester.getRect(find.byType(BotaoEditarPerfil));
      final rSairAluno = tester.getRect(find.byType(BotaoSairPerfil));
      final rNomeAluno = tester.getRect(find.text('Ana Ramos'));
      final rLogoAluno = tester.getRect(_logoPerfil);

      // Professor.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            perfilProfessorProvider.overrideWith((ref) => _professor),
          ],
          child: appDeTeste(
            const PerfilProfessorScreen(mostrarNavegacaoInferior: false),
            semAnimacoes: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final fundoProf = tester
          .widget<Scaffold>(find.byType(Scaffold))
          .backgroundColor;
      final cabProf = tester.widget<CabecalhoPerfil>(
        find.byType(CabecalhoPerfil),
      );
      final caixaProf = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(CabecalhoPerfil),
              matching: find.byType(Container),
            )
            .first,
      );

      expect(fundoProf, fundoAluno);
      expect(fundoProf, fundoTelaPerfil);
      // Cabeçalho: mesma posição e largura, margem, raio e borda (a altura
      // depende do tamanho do nome).
      final rCab = tester.getRect(find.byType(CabecalhoPerfil));
      expect(rCab.topLeft, rCabAluno.topLeft);
      expect(rCab.width, rCabAluno.width);
      expect(caixaProf.margin, caixaAluno.margin);
      expect(caixaProf.padding, caixaAluno.padding);
      final decoAluno = caixaAluno.decoration! as BoxDecoration;
      final decoProf = caixaProf.decoration! as BoxDecoration;
      expect(decoProf.borderRadius, decoAluno.borderRadius);
      expect(decoProf.border, decoAluno.border);
      // Diferença permitida: a cor.
      expect(cabAluno.cor, const Color(0xFF2A327B));
      expect(cabProf.cor, corInstitucional);
      final rLogo = tester.getRect(_logoPerfil);
      expect(rLogo.left, rLogoAluno.left);
      expect(rLogo.size, rLogoAluno.size);
      final nomeProf = tester.widget<Text>(find.text('Carla Nunes'));
      expect(nomeProf.style!.fontSize, 18);
      expect(tester.getRect(find.text('Carla Nunes')).left, rNomeAluno.left);

      // Campos: mesmo componente e a mesma posição do primeiro.
      expect(find.byType(CampoPerfil), findsNWidgets(3));
      final rEmail = tester.getRect(find.byType(CampoPerfil).first);
      expect(rEmail.left, rEmailAluno.left);
      expect(rEmail.width, rEmailAluno.width);
      expect(rEmail.height, rEmailAluno.height);
      // Mesmo espaço entre o cabeçalho e o primeiro campo.
      expect(rEmail.top - rCab.bottom, rEmailAluno.top - rCabAluno.bottom);
      expect(find.text('E-mail'), findsOneWidget);
      expect(find.text('Telefone'), findsOneWidget);
      expect(find.text('CPF'), findsOneWidget);
      expect(find.text('(11) 98765-0200'), findsOneWidget);
      expect(find.text('987.000.012-60'), findsOneWidget);

      // Botões: mesmos componentes, mesmo tamanho; Sair abaixo de Editar.
      final rEditar = tester.getRect(find.byType(BotaoEditarPerfil));
      final rSair = tester.getRect(find.byType(BotaoSairPerfil));
      expect(rEditar.size, rEditarAluno.size);
      expect(rSair.size, rSairAluno.size);
      expect(rEditar.left, rEditarAluno.left);
      expect(rSair.top - rEditar.bottom, rSairAluno.top - rEditarAluno.bottom);
      expect(tester.takeException(), isNull);
    });
  });
}
