import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/network/api_client.dart';
import 'package:grazifit_app/features/auth/state/auth_controller.dart';
import 'package:grazifit_app/features/auth/state/auth_state.dart';
import 'package:grazifit_app/features/pessoas/data/professor_repository.dart';
import 'package:grazifit_app/features/pessoas/screens/perfil_professor_screen.dart';
import 'package:grazifit_app/features/pessoas/state/perfil_professor_providers.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared/dtos/auth_dto.dart';

class _SessaoProfessor extends AuthController {
  @override
  AuthState build() => AuthState(
    status: AuthStatus.autenticado,
    sessao: LoginResponseDto(
      accessToken: 'token-teste',
      expiresIn: 3600,
      id: 23,
      papel: 'professor',
      nome: 'Nome da sessão',
    ),
  );
}

const _professor = Professor(
  idProfessor: 1,
  nome: 'Carla Nunes',
  email: 'carla@exemplo.com',
  telefone: '11987650200',
  status: true,
  cpf: '98700001260',
);

void main() {
  testWidgets('perfil usa o cadastro do professor logado e preenche a edição', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final requisicoes = <http.Request>[];
    final dados = <String, dynamic>{
      'id_professor': 23,
      'nome': 'Carla Nunes',
      'email': 'carla@exemplo.com',
      'telefone': '11987650200',
      'cpf': '98700001260',
      'status': true,
      'data_cadastro': '2025-03-12',
      'endereco': {
        'rua': 'Rua das Flores',
        'numero': '120',
        'bairro': 'Centro',
        'cidade': 'Cascavel',
        'uf': 'PR',
        'cep': '85800000',
        'pais': 'Brasil',
      },
    };
    final api = ApiClient(
      baseUrl: 'http://api.teste',
      client: MockClient((r) async {
        requisicoes.add(r);
        if (r.method == 'PATCH') {
          dados.addAll(jsonDecode(r.body) as Map<String, dynamic>);
        }
        return http.Response(jsonEncode(dados), 200);
      }),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_SessaoProfessor.new),
          apiClientProvider.overrideWithValue(api),
        ],
        child: const MaterialApp(home: PerfilProfessorScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(requisicoes.single.url.path, '/professor/23');
    expect(find.text('Carla Nunes'), findsOneWidget);
    expect(find.text('carla@exemplo.com'), findsOneWidget);
    expect(find.text('Professor(a) desde 12/03/2025'), findsOneWidget);
    await tester.tap(find.text('Editar perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Rua das Flores'), findsOneWidget);
    expect(find.text('85800-000'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).first,
      'Carla Atualizada',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Rua das Flores'),
      'Rua Atualizada',
    );
    await tester.tap(find.text('Salvar alterações'));
    await tester.pumpAndSettle();
    expect(requisicoes.map((r) => r.method), ['GET', 'PATCH', 'GET']);
    final alteracao = jsonDecode(requisicoes[1].body) as Map<String, dynamic>;
    expect(alteracao['nome'], 'Carla Atualizada');
    expect((alteracao['endereco'] as Map)['cep'], '85800000');
    expect((alteracao['endereco'] as Map)['rua'], 'Rua Atualizada');
    expect(alteracao.keys, unorderedEquals(['nome', 'telefone', 'endereco']));
    expect(find.text('Carla Atualizada'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('cabeçalho mostra Professor(a) desde a data de cadastro', (
    tester,
  ) async {
    const comData = Professor(
      idProfessor: 1,
      nome: 'Carla Nunes',
      email: 'carla@exemplo.com',
      telefone: '11987650200',
      status: true,
      cpf: '98700001260',
      desde: '12/03/2025',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          perfilProfessorProvider.overrideWith((ref) async => comData),
        ],
        child: const MaterialApp(home: PerfilProfessorScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Professor(a) desde 12/03/2025'), findsOneWidget);
  });

  testWidgets('cabeçalho mostra só Professora sem data de cadastro', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          perfilProfessorProvider.overrideWith((ref) async => _professor),
        ],
        child: const MaterialApp(home: PerfilProfessorScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Professor(a)'), findsOneWidget);
    expect(find.textContaining('desde'), findsNothing);
  });

  test('Professor.fromJson converte data_cadastro em dd/MM/aaaa', () {
    final professor = Professor.fromJson({
      'id_professor': 1,
      'nome': 'Carla Nunes',
      'email': 'carla@exemplo.com',
      'telefone': '11987650200',
      'status': true,
      'data_cadastro': '2025-03-12',
    });

    expect(professor.desde, '12/03/2025');
  });

  testWidgets('mostra telefone e CPF do professor com máscara', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          perfilProfessorProvider.overrideWith((ref) async => _professor),
        ],
        child: const MaterialApp(home: PerfilProfessorScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('(11) 98765-0200'), findsOneWidget);
    expect(find.text('987.000.012-60'), findsOneWidget);
    expect(find.text('11987650200'), findsNothing);
    expect(find.text('98700001260'), findsNothing);
  });
}
