import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show RouteSettings;
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/search_result_type.dart';
import 'analytics_state.dart';

// Keep performance reports useful without sending entry IDs, searched words,
// OTP email addresses, story identifiers or the original route arguments.
RouteSettings diagnosticRoute(RouteSettings? route) {
  final name = route?.name;
  if (name == null) return const RouteSettings();
  final path = name.split(RegExp(r'[?#]')).first;
  const screens = [
    '/introduction',
    '/login',
    '/verify-otp',
    '/exercise',
    '/entry',
    '/zidin',
    '/about',
    '/quality-control',
    '/license',
    '/privacy-policy',
    '/settings',
  ];
  if (path == '/') return const RouteSettings(name: '/');
  for (final screen in screens) {
    if (path == screen || path.startsWith('$screen/')) {
      return RouteSettings(name: screen);
    }
  }
  return const RouteSettings(name: '/other');
}

class AnalyticsSettingsState extends ChangeNotifier {
  final SharedPreferences prefs;
  final AnalyticsState events = AnalyticsState();
  bool get enabled => _enabled;
  bool _enabled;
  int _generation = 0;
  int get generation => _generation;
  Future<void> _change = Future.value();
  bool _running = false;

  AnalyticsSettingsState(this.prefs)
    : _enabled = prefs.getBool('analyticsEnabled') ?? false {
    if (_enabled) _configure();
  }

  bool permits(int request) => enabled && request == generation;

  void recordClick(SearchResultType result) {
    if (enabled) events.clickSearchResultType(result);
  }

  void setEnabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
    _generation++;
    events.clear();
    unawaited(prefs.setBool('analyticsEnabled', value));
    _configure();
    notifyListeners();
  }

  // Native startup and teardown must finish in order on rapid toggles.
  // An opt-out immediately invalidates any pending upload.
  void _configure() {
    if (!kReleaseMode) return;
    final request = generation;
    _change = _change
        .then((_) async {
          if (_running) {
            await Sentry.close();
            _running = false;
          }
          if (!permits(request)) return;
          await SentryFlutter.init((options) {
            options.dsn =
                "https://1fc4b551176d3b595bfc45748e3111c8@o4505785577373696.ingest.sentry.io/4505785578487808";
            options.tracesSampleRate = 0.1;
            options.sendDefaultPii = false;
            options.enablePrintBreadcrumbs = false;
            options.beforeSend = (event, _) => permits(request) ? event : null;
            options.beforeSendTransaction = (event) =>
                permits(request) ? event : null;
            options.beforeBreadcrumb = (crumb, _) =>
                permits(request) && crumb?.category != 'navigation'
                ? crumb
                : null;
          });
          _running = true;
        })
        .catchError((Object _) {
          // Optional diagnostics must never interrupt dictionary use.
        });
  }
}
