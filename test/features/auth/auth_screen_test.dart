import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prashnix/features/auth/presentation/screens/auth_screen.dart';
import 'package:prashnix/features/auth/presentation/providers/auth_provider.dart';

class MockAuthNotifier extends AuthNotifier {
  String? lastIdentifier;
  String? lastPassword;

  @override
  AuthStateData build() {
    return AuthStateData(mode: AuthMode.signIn);
  }

  @override
  Future<bool> authenticate({
    required String identifier,
    required String password,
  }) async {
    lastIdentifier = identifier;
    lastPassword = password;
    return true;
  }
}

void main() {
  late MockAuthNotifier mockNotifier;

  setUp(() {
    mockNotifier = MockAuthNotifier();
  });

  Widget createAuthScreen() {
    return ProviderScope(
      overrides: [
        authProvider.overrideWith(() => mockNotifier),
      ],
      child: const MaterialApp(
        home: AuthScreen(),
      ),
    );
  }

  testWidgets('AuthScreen initial state shows LOG IN mode with mascot and LOG IN button', (tester) async {
    await tester.pumpWidget(createAuthScreen());
    await tester.pumpAndSettle();

    // 1. Verify Header & Mascot presence
    expect(find.text('PRASHNIX'), findsOneWidget);
    expect(find.text('Welcome back, Cadet! 👮‍♂️'), findsOneWidget);
    expect(find.text('Log in to protect your streak & daily practice.'), findsOneWidget);

    // 2. Verify segmented tabs
    expect(find.text('LOG IN'), findsWidgets); // Tab + Primary Button
    expect(find.text('SIGN IN'), findsWidgets); // Tab + bottom toggle prompt

    // 3. Verify fields for Log In mode
    expect(find.text('EMAIL ADDRESS'), findsOneWidget);
    expect(find.text('PASSWORD'), findsOneWidget);
    expect(find.text('CONFIRM PASSWORD'), findsNothing);
    expect(find.text('FORGOT PASSWORD?'), findsOneWidget);

    // 4. Verify Google Button
    expect(find.text('CONTINUE WITH GOOGLE'), findsOneWidget);
  });

  testWidgets('AuthScreen switching to SIGN IN shows SIGN IN button and confirm password', (tester) async {
    await tester.pumpWidget(createAuthScreen());
    await tester.pumpAndSettle();

    // Tap the 'SIGN IN' tab to switch to account creation mode
    final signInTabFinder = find.widgetWithText(Center, 'SIGN IN');
    await tester.tap(signInTabFinder);
    await tester.pumpAndSettle();

    // 1. Mascot greeting updates
    expect(find.text('Jai Hind, Cadet! 👮‍♂️'), findsOneWidget);
    expect(find.text('Sign in to start your Maharashtra Police training!'), findsOneWidget);

    // 2. Confirm password field appears
    expect(find.text('CONFIRM PASSWORD'), findsOneWidget);

    // 3. Forgot password disappears
    expect(find.text('FORGOT PASSWORD?'), findsNothing);

    // 4. Terms and conditions appears
    expect(find.text('By creating an account, you agree to our Terms & Conditions'), findsOneWidget);

    // 5. Switching back to LOG IN tab works
    final logInTabFinder = find.widgetWithText(Center, 'LOG IN');
    await tester.tap(logInTabFinder);
    await tester.pumpAndSettle();

    expect(find.text('Welcome back, Cadet! 👮‍♂️'), findsOneWidget);
    expect(find.text('CONFIRM PASSWORD'), findsNothing);
  });

  testWidgets('AuthScreen validates empty and invalid email fields', (tester) async {
    await tester.pumpWidget(createAuthScreen());
    await tester.pumpAndSettle();

    // Tap submit button with empty fields
    await tester.tap(find.text('LOG IN').last);
    await tester.pumpAndSettle();

    // Error text should appear
    expect(find.text('Please enter your email'), findsOneWidget);
  });
}
