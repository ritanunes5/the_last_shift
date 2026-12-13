import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:the_last_shift/screens/settings_screen.dart';
import 'package:the_last_shift/screens/about_screen.dart';
import 'package:the_last_shift/services/menu_audio_service.dart';

void main() {
  testWidgets(
    'Definições apresentam controlo de áudio e permitem abrir Sobre',
    (WidgetTester tester) async {
      final router = GoRouter(
        initialLocation: '/settings',
        routes: [
          GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
          GoRoute(path: '/about', builder: (_, _) => const AboutScreen()),
        ],
      );

      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(theme: ThemeData.dark(), routerConfig: router),
      );

      await tester.pumpAndSettle();

      expect(find.text('DEFINIÇÕES'), findsOneWidget);

      expect(find.text('Música e efeitos sonoros'), findsOneWidget);

      expect(find.byType(SwitchListTile), findsOneWidget);

      final soundSwitch = tester.widget<SwitchListTile>(
        find.byType(SwitchListTile),
      );

      expect(soundSwitch.value, !MenuAudioService.mutedListenable.value);

      expect(find.text('Sobre o The Last Shift'), findsOneWidget);

      await tester.tap(find.text('Sobre o The Last Shift'));

      await tester.pumpAndSettle();

      expect(find.byType(AboutScreen), findsOneWidget);

      expect(find.text('SOBRE'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Ecrã Sobre apresenta informações e abre licenças de software', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: ThemeData.dark(), home: const AboutScreen()),
    );

    await tester.pumpAndSettle();

    expect(find.text('THE LAST SHIFT'), findsOneWidget);

    expect(find.text('Versão 1.0.0'), findsOneWidget);

    expect(find.text('O JOGO'), findsOneWidget);

    final licenseButton = find.text('LICENÇAS DE SOFTWARE');

    await tester.scrollUntilVisible(
      licenseButton,
      250,
      scrollable: find.byType(Scrollable),
    );

    expect(licenseButton, findsOneWidget);

    await tester.tap(licenseButton);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(LicensePage), findsOneWidget);

    final licensePage = tester.widget<LicensePage>(find.byType(LicensePage));

    expect(licensePage.applicationName, 'The Last Shift');

    expect(licensePage.applicationVersion, '1.0.0');

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
