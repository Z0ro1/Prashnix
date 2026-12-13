import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prashnix/core/l10n/app_strings.dart';
import 'package:prashnix/features/profile/presentation/providers/settings_provider.dart';
import 'package:prashnix/features/profile/presentation/screens/settings_screen.dart';

class _TestSettingsNotifier extends SettingsNotifier {
  final SettingsState initialState;
  _TestSettingsNotifier(this.initialState);

  @override
  SettingsState build() => initialState;

  @override
  Future<void> setAppLanguage(String lang) async {
    state = state.copyWith(appLanguage: lang);
  }
}

void main() {
  testWidgets('SettingsScreen opens Bug Report / Feedback bottom sheet when tapped', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(
            () => _TestSettingsNotifier(const SettingsState(appLanguage: 'en')),
          ),
        ],
        child: const MaterialApp(
          home: SettingsScreen(),
        ),
      ),
    );

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Quick Navigation'), findsNothing);
    expect(find.text('Home Screen / मुख्य पृष्ठ'), findsNothing);
    expect(find.byIcon(Icons.home_rounded), findsOneWidget);

    // Ensure no Devanagari text leaks when English language is active
    for (final textWidget in tester.widgetList<Text>(find.byType(Text))) {
      expect(AppStrings.containsDevanagari(textWidget.data ?? ''), isFalse,
          reason: 'Unexpected Marathi text in English Settings UI: ${textWidget.data}');
    }

    // Scroll until tile is visible
    await tester.scrollUntilVisible(find.text('Report a Bug / Feedback'), 120);
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 80));
    await tester.pumpAndSettle();

    // Tap Report a Bug / Feedback
    await tester.tap(find.text('Report a Bug / Feedback'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Bottom sheet should appear with category chips and textfield
    expect(find.text('Report a Bug or Feedback'), findsOneWidget);
    expect(find.text('UI Bug'), findsOneWidget);
    expect(find.text('SUBMIT FEEDBACK'), findsOneWidget);
  });

  testWidgets('SettingsScreen switches live between English and Marathi when App Language is tapped', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(
            () => _TestSettingsNotifier(const SettingsState(appLanguage: 'en')),
          ),
        ],
        child: const MaterialApp(
          home: SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('App Language'), findsOneWidget);

    await tester.tap(find.text('App Language'));
    await tester.pumpAndSettle();

    expect(find.text('सेटिंग्ज'), findsOneWidget);
    expect(find.text('ॲपची भाषा'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
  });

  testWidgets('SettingsScreen opens Help Center & FAQ modal when tapped', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(
            () => _TestSettingsNotifier(const SettingsState(appLanguage: 'en')),
          ),
        ],
        child: const MaterialApp(
          home: SettingsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Ensure tile is centered cleanly in the viewport below AppBar
    await Scrollable.ensureVisible(
      tester.element(find.text('Help Center')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();

    // Tap Help Center
    await tester.tap(find.text('Help Center'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Modal should appear with FAQ header and close button
    expect(find.text('Help Center & FAQ'), findsOneWidget);
    expect(find.text('CLOSE'), findsOneWidget);
  });

  testWidgets('SettingsScreen opens Log Out confirmation dialog when tapped', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(
            () => _TestSettingsNotifier(const SettingsState(appLanguage: 'en')),
          ),
        ],
        child: const MaterialApp(
          home: SettingsScreen(),
        ),
      ),
    );

    // Scroll until tile is visible
    await tester.scrollUntilVisible(find.text('Log Out'), 200);
    await tester.pumpAndSettle();

    // Tap Log Out
    await tester.tap(find.text('Log Out'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Dialog should ask for confirmation
    expect(find.text('Log Out?'), findsOneWidget);
    expect(find.text('CANCEL'), findsOneWidget);
  });
}
