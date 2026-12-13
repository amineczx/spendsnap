import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:spendsnap/features/auth/bloc/auth_bloc.dart';
import 'package:spendsnap/features/auth/view/login_page.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  late MockAuthBloc bloc;

  setUpAll(() => registerFallbackValue(const AuthStarted()));
  setUp(() => bloc = MockAuthBloc());

  Future<void> pumpLogin(WidgetTester tester, AuthState state) {
    when(() => bloc.state).thenReturn(state);
    return tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: bloc,
        child: const MaterialApp(home: LoginPage()),
      ),
    );
  }

  final submit = find.widgetWithText(FilledButton, 'Se connecter');

  testWidgets('validates the fields before calling the bloc', (tester) async {
    await pumpLogin(tester, const AuthState.unauthenticated());

    await tester.tap(submit);
    await tester.pump();

    expect(find.text('Entrez un e-mail valide'), findsOneWidget);
    expect(find.text('Entrez votre mot de passe'), findsOneWidget);
    verifyNever(() => bloc.add(any()));
  });

  testWidgets('sends the typed credentials', (tester) async {
    await pumpLogin(tester, const AuthState.unauthenticated());

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, ' demo@spendsnap.dev ');
    await tester.enterText(fields.last, 'demo1234');
    await tester.tap(submit);

    verify(
      () => bloc.add(
        const AuthLoginRequested(
          email: 'demo@spendsnap.dev',
          password: 'demo1234',
        ),
      ),
    ).called(1);
  });

  testWidgets('shows the error message', (tester) async {
    await pumpLogin(
      tester,
      const AuthState.unauthenticated(error: 'Mot de passe incorrect'),
    );

    expect(find.text('Mot de passe incorrect'), findsOneWidget);
  });
}
