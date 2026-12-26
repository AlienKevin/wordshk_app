import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordshk/l10n/generated/app_localizations.dart';
import 'package:wordshk/pages/introduction_page.dart';
import 'package:wordshk/states/language_state.dart';

void main() {
  for (final bottom in [0.0, 24.0, 34.0, 48.0]) {
    testWidgets('privacy notice closes above a $bottom point system bar', (
      tester,
    ) async {
      const screen = Size(412, 914);
      final view = tester.view;
      view.devicePixelRatio = 1;
      view.physicalSize = screen;
      view.viewPadding = FakeViewPadding(bottom: bottom);
      view.padding = FakeViewPadding(bottom: bottom);
      addTearDown(() {
        view.resetPadding();
        view.resetViewPadding();
        view.resetPhysicalSize();
        view.resetDevicePixelRatio();
      });
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LanguageState(prefs),
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: IntroductionPage(prefs: prefs),
          ),
        ),
      );
      await tester.pump();
      final notice = tester
          .widgetList<Text>(find.byType(Text))
          .map((label) => label.textSpan)
          .whereType<TextSpan>()
          .expand((span) => span.children ?? const <InlineSpan>[])
          .whereType<TextSpan>()
          .singleWhere((span) => span.text == 'the privacy policy');
      (notice.recognizer! as TapGestureRecognizer).onTap!();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      final close = find.widgetWithText(TextButton, 'Close');
      expect(close, findsOneWidget);
      expect(tester.getRect(close).bottom, screen.height - bottom);
      await tester.tap(close);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(close, findsNothing);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    });
  }
}
