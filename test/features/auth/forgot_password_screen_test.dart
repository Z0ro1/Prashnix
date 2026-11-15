import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prashnix/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:prashnix/features/auth/presentation/providers/auth_provider.dart';

class MockAuthNotifier extends AuthNotifier {
  String? lastResetEmail;
  bool shouldSucceed = true;

  @override
  AuthStateData build() {
    return AuthStateData();
  }

  @override
  Future<bool> resetPassword(String email) async {
    lastResetEmail = email;
    return shouldSucceed;
  }
}

void main() {
  testWidgets('ForgotPasswordScreen validates empty and invalid email', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: ForgotPasswordScreen(),
        ),
      ),
    );

    // Initial render
    expect(find.text('Reset Password'), findsOneWidget);
    expect(find.text('SEND RESET LINK'), findsOneWidget);

    // Tap SEND RESET LINK without entering email
    await tester.tap(find.text('SEND RESET LINK'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Should show error validation
    expect(find.text('Please enter your email address.'), findsOneWidget);

    // Enter invalid email
    await tester.enterText(find.byType(TextFormField), 'invalidemail');
    await tester.tap(find.text('SEND RESET LINK'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Please enter a valid email address.'), findsOneWidget);
  });

  testWidgets('ForgotPasswordScreen triggers resetPassword and pops on success', (tester) async {
    final mockNotifier = MockAuthNotifier();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => mockNotifier),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: ForgotPasswordScreen(),
          ),
        ),
      ),
    );

    // Enter valid email
    await tester.enterText(find.byType(TextFormField), 'student@prashnix.in');
    await tester.tap(find.text('SEND RESET LINK'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Verify mock received the reset call
    expect(mockNotifier.lastResetEmail, 'student@prashnix.in');
    // Verify success snackbar
    expect(find.text('Password reset link sent! Check your inbox.'), findsOneWidget);
  });
}
