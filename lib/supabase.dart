import 'package:supabase_flutter/supabase_flutter.dart';

import './app_config.dart';

loadSupabase() async {
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );
}
// GoTrue also emits refresh failures to every listener. An offline refresh
// leaves the persisted session intact and GoTrue schedules its own retry.
// Pass all other errors through for normal reporting.
Stream<AuthState> sessionEvents(Stream<AuthState> events) {
  return events.handleError((Object _) {},
      test: (error) => error is AuthRetryableFetchException);
}
