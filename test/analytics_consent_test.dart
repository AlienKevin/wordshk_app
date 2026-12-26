import 'package:flutter/widgets.dart' show RouteSettings;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordshk/aws_service.dart';
import 'package:wordshk/models/search_result_type.dart';
import 'package:wordshk/states/analytics_settings_state.dart';
import 'package:wordshk/states/analytics_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('diagnostic screen names never include arguments or user input', () {
    for (final item in {
      '/verify-otp?email=test%40example.net': '/verify-otp',
      '/entry/not-published/小明': '/entry',
      '/entry/id/92338?key=1': '/entry',
      '/zidin/詞語#123': '/zidin',
      '/exercise/stories/some-story': '/exercise',
      '/private': '/other',
      '/?text=hello': '/',
    }.entries) {
      final route = diagnosticRoute(
        RouteSettings(name: item.key, arguments: item.key),
      );
      expect(route.name, item.value);
      expect(route.arguments, isNull);
    }
    expect(diagnosticRoute(null).name, isNull);
  });

  test('no events or analytics identity before a new user opts in', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final state = AnalyticsSettingsState(prefs);
    state.recordClick(SearchResultType.variant);
    expect(state.enabled, isFalse);
    expect(state.events.searchResultTypesClicked, isEmpty);
    expect(prefs.containsKey('userId'), isFalse);
    expect(
      await AwsService().sendMessage(
        'never sent',
        permitted: () => state.enabled,
      ),
      isFalse,
    );
  });

  for (final enabled in [true, false]) {
    test('retains saved sharing choice of $enabled', () async {
      SharedPreferences.setMockInitialValues({'analyticsEnabled': enabled});
      final state = AnalyticsSettingsState(
        await SharedPreferences.getInstance(),
      );
      expect(state.enabled, enabled);
      state.recordClick(SearchResultType.pr);
      expect(state.events.searchResultTypesClicked.length, enabled ? 1 : 0);
    });
  }

  test(
    'withdrawing consent clears events and invalidates prior sends',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final state = AnalyticsSettingsState(prefs);
      state.setEnabled(true);
      final request = state.generation;
      state.recordClick(SearchResultType.pr);
      state.events.addResultNotFound(ResultNotFound('sample'));
      expect(state.permits(request), isTrue);
      state.setEnabled(false);
      state.recordClick(SearchResultType.eg);
      expect(prefs.getBool('analyticsEnabled'), isFalse);
      state.setEnabled(true);
      expect(state.permits(request), isFalse);
      expect(state.events.searchResultTypesClicked, isEmpty);
      expect(state.events.resultNotFounds, isEmpty);
    },
  );

  test('pending usage counts stay bounded during prolonged offline use', () {
    final state = AnalyticsState();
    for (int i = 0; i < 1500; i++) {
      state.clickSearchResultType(SearchResultType.pr);
    }
    expect(state.searchResultTypesClicked.length, AnalyticsState.maxEvents);
    expect(state.toJson()['searchResultTypesClicked'], [
      {'name': 'pr', 'count': AnalyticsState.maxEvents},
    ]);
  });
}
