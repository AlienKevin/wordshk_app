import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordshk/models/entry.dart';
import 'package:wordshk/widgets/entry/entry_mandarin_variants.dart';

void main() {
  testWidgets('Mandarin translations keep the tappable notice icon', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EntryMandarinVariants(
            label: '普通話',
            mandarinVariants: [
              MandarinVariant('请', [0]),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final icon = find.byType(SvgPicture);
    expect(icon, findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tap(icon);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('普通话翻译由人工智能生成'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(icon, findsOneWidget);
  });
}
