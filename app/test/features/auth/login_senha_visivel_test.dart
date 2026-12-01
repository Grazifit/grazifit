import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/features/auth/data/auth_repository.dart';
import 'package:grazifit_app/features/auth/screens/login_screen.dart';
import 'package:grazifit_app/features/auth/state/auth_controller.dart';
import 'package:shared/dtos/auth_dto.dart';

class _AuthRecusaSempre implements AuthRepository {
  @override
  Future<LoginResponseDto> login({
    required String email,
    required String senha,
  }) async => throw const ApiException(statusCode: 401);
}

void main() {
  testWidgets(
    'com a senha visível e credenciais inválidas, o campo de senha continua '
    'aceitando digitar e apagar',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_AuthRecusaSempre()),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );

      final campos = find.byType(TextField);
      final email = campos.at(0);
      final senha = campos.at(1);
      TextField senhaWidget() => tester.widget<TextField>(senha);

      await tester.enterText(email, 'ana@exemplo.com');
      await tester.tap(find.byTooltip('Mostrar senha'));
      await tester.pump();
      expect(senhaWidget().obscureText, isFalse);

      await tester.enterText(senha, 'senha-errada');
      await tester.tap(find.text('Entrar'));
      await tester.pumpAndSettle();

      expect(find.text('E-mail ou senha inválidos'), findsOneWidget);
      expect(senhaWidget().focusNode!.hasFocus, isTrue);

      await tester.enterText(senha, 'senha-errada2');
      await tester.pump();
      expect(senhaWidget().controller!.text, 'senha-errada2');
      expect(find.text('E-mail ou senha inválidos'), findsNothing);

      await tester.enterText(senha, '');
      await tester.pump();
      expect(senhaWidget().controller!.text, isEmpty);
    },
  );
}