import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prashnix/core/state/user_state.dart';
import 'package:prashnix/core/theme/app_colors.dart';
import 'package:prashnix/core/theme/app_theme.dart';
import 'package:prashnix/features/profile/presentation/providers/settings_provider.dart';
import 'package:prashnix/features/profile/presentation/screens/edit_profile_screen.dart';

class _TestSettingsNotifier extends SettingsNotifier {
  final SettingsState initial;
  _TestSettingsNotifier(this.initial);

  @override
  SettingsState build() => initial;
}

class _TestUserStore extends UserStore {
  @override
  UserModel build() => const UserModel(
        username: 'SAURAV',
        avatarId: 'karan.webp',
        selectedDistrict: 'Nashik',
      );
}

void main() {
  Widget buildHarness({required ThemeData theme}) {
    return ProviderScope(
      overrides: [
        settingsProvider.overrideWith(
          () => _TestSettingsNotifier(const SettingsState(appLanguage: 'en')),
        ),
        userStoreProvider.overrideWith(_TestUserStore.new),
      ],
      child: MaterialApp(
        theme: theme,
        home: const EditProfileScreen(),
      ),
    );
  }

  testWidgets('EditProfileScreen uses light background in Light Theme', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme));
    await tester.pumpAndSettle();

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, AppColors.backgroundLight);
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('SAURAV'), findsOneWidget);
  });

  testWidgets('EditProfileScreen uses dark background in Dark Theme', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(buildHarness(theme: AppTheme.darkTheme));
    await tester.pumpAndSettle();

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, AppColors.backgroundDark);
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('SAURAV'), findsOneWidget);
  });
}
