import 'package:flutter/material.dart' hide SearchBar;
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordshk/l10n/generated/app_localizations.dart';
import 'package:wordshk/states/input_mode_state.dart';
import 'package:wordshk/states/romanization_state.dart';
import 'package:wordshk/states/search_query_state.dart';
import 'package:wordshk/widgets/search_bar.dart';

void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets(
      'search focus after the software keyboard hides on ${platform.name}',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        KeyboardVisibilityTesting.setVisibilityForTesting(false);
        final query = SearchQueryState();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => InputModeState()),
              ChangeNotifierProvider(create: (_) => RomanizationState(prefs)),
              ChangeNotifierProvider.value(value: query),
            ],
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: SearchBar()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final field = find.byKey(const Key('SearchBarTextField'));
        await tester.tap(field);
        await tester.pump();
        KeyboardVisibilityTesting.setVisibilityForTesting(true);
        await tester.pump();
        tester.testTextInput.enterText('th');
        await tester.pump();
        final focus = tester.widget<TextField>(field).focusNode!;
        expect(focus.hasFocus, isTrue);
        expect(query.query, 'th');

        // UIKit also sends a hide event when a hardware keyboard connects.
        KeyboardVisibilityTesting.setVisibilityForTesting(false);
        await tester.pump();
        await tester.pump();
        if (platform == TargetPlatform.iOS) {
          expect(focus.hasFocus, isTrue);
          // Continue in the same field without requesting focus again.
          tester.testTextInput.enterText('thanks');
          await tester.pump();
          expect(query.query, 'thanks');
        } else {
          expect(focus.hasFocus, isFalse);
          expect(query.query, 'th');
        }

        // An explicit dismissal still works on both platforms.
        focus.unfocus();
        await tester.pump();
        expect(focus.hasFocus, isFalse);
        await tester.pumpWidget(const SizedBox());
        query.dispose();
      },
      variant: TargetPlatformVariant.only(platform),
    );
  }
}
