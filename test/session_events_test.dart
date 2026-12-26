import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wordshk/supabase.dart';

void main() {
  test(
    'offline refresh keeps the stream alive for recovery and sign-out',
    () async {
      final events = StreamController<AuthState>();
      final seen = sessionEvents(
        events.stream,
      ).map((data) => data.event).toList();
      events.add(AuthState(AuthChangeEvent.signedIn, null));
      events.addError(AuthRetryableFetchException());
      events.add(AuthState(AuthChangeEvent.tokenRefreshed, null));
      events.add(AuthState(AuthChangeEvent.signedOut, null));
      await events.close();
      expect(await seen, [
        AuthChangeEvent.signedIn,
        AuthChangeEvent.tokenRefreshed,
        AuthChangeEvent.signedOut,
      ]);
    },
  );

  test('unrelated session failures remain visible', () async {
    final error = StateError('unexpected');
    await expectLater(
      sessionEvents(Stream<AuthState>.error(error)).drain<void>(),
      throwsA(same(error)),
    );
  });
}
