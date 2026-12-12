import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/components/member_avatar.dart';
import 'package:app/pages/login_page.dart';
import 'package:app/pages/register_page.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

LoginPage _loginPage({
  bool isLoading = false,
  String? errorMessage,
  Function()? onLogin,
  Function()? onRegister,
}) {
  return LoginPage(
    email: '',
    password: '',
    obscurePassword: true,
    isLoading: isLoading,
    errorMessage: errorMessage,
    onEmailChanged: (_) {},
    onPasswordChanged: (_) {},
    onTogglePassword: () {},
    onLogin: onLogin ?? () {},
    onRegister: onRegister ?? () {},
  );
}

void main() {
  testWidgets('Inicio de sesión: campos y sin accesos de prueba', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(_loginPage()));

    expect(find.text('Recomendador de Eventos'), findsOneWidget);
    expect(find.byKey(const Key('email_input')), findsOneWidget);
    expect(find.byKey(const Key('password_input')), findsOneWidget);
    expect(find.byKey(const Key('login_button')), findsOneWidget);
    expect(find.byKey(const Key('quick_login_admin')), findsNothing);
    expect(find.byKey(const Key('login_error_text')), findsNothing);
  });

  testWidgets('Inicio de sesión: muestra el error que le llega (CA-2)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(_loginPage(errorMessage: 'Correo o contraseña incorrectos')),
    );

    expect(find.text('Correo o contraseña incorrectos'), findsOneWidget);
  });

  testWidgets('Inicio de sesión: avisa al pulsar los botones', (
    tester,
  ) async {
    var logins = 0;
    var registers = 0;
    await tester.pumpWidget(
      _wrap(
        _loginPage(onLogin: () => logins++, onRegister: () => registers++),
      ),
    );

    await tester.ensureVisible(find.byKey(const Key('login_button')));
    await tester.tap(find.byKey(const Key('login_button')));
    await tester.ensureVisible(find.byKey(const Key('open_register_button')));
    await tester.tap(find.byKey(const Key('open_register_button')));

    expect(logins, 1);
    expect(registers, 1);
  });

  testWidgets('Inicio de sesión: mientras carga no se puede volver a enviar', (
    tester,
  ) async {
    var logins = 0;
    await tester.pumpWidget(
      _wrap(_loginPage(isLoading: true, onLogin: () => logins++)),
    );

    await tester.ensureVisible(find.byKey(const Key('login_button')));
    await tester.tap(find.byKey(const Key('login_button')), warnIfMissed: false);

    expect(logins, 0);
  });

  testWidgets('Registro: campos y botón de crear cuenta', (tester) async {
    var registers = 0;
    await tester.pumpWidget(
      _wrap(
        RegisterPage(
          name: '',
          organizationName: '',
          email: '',
          password: '',
          obscurePassword: true,
          isLoading: false,
          errorMessage: 'Ya existe una cuenta con ese correo',
          onNameChanged: (_) {},
          onOrganizationNameChanged: (_) {},
          onEmailChanged: (_) {},
          onPasswordChanged: (_) {},
          onTogglePassword: () {},
          onRegister: () => registers++,
          onBack: () {},
        ),
      ),
    );

    expect(find.byKey(const Key('register_name_input')), findsOneWidget);
    expect(find.byKey(const Key('register_organization_input')), findsOneWidget);
    expect(find.byKey(const Key('register_email_input')), findsOneWidget);
    expect(find.byKey(const Key('register_password_input')), findsOneWidget);
    expect(find.text('Ya existe una cuenta con ese correo'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('register_button')));
    await tester.tap(find.byKey(const Key('register_button')));

    expect(registers, 1);
  });

  testWidgets('Foto de perfil: sin foto muestra las iniciales (F-09 CA-3)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const MemberAvatar(name: 'Sofía Gómez', imageUrl: null)),
    );

    expect(find.byKey(const Key('avatar_initials')), findsOneWidget);
    expect(find.text('SG'), findsOneWidget);
  });
}
