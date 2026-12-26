import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wordshk/powersync.dart' as powersync;
import 'package:wordshk/supabase.dart';

class LoginState extends ChangeNotifier {
  bool _isLoggedIn = false;
  StreamSubscription<AuthState>? _subscription;

  bool get isLoggedIn => _isLoggedIn;

  LoginState() {
    listen();
  }

  // Keep exactly one listener, even after repeated sign-ins.
  void listen() {
    _subscription?.cancel();
    _update(powersync.isLoggedIn());
    _subscription = sessionEvents(
      Supabase.instance.client.auth.onAuthStateChange,
    ).listen((data) {
      if (data.event == AuthChangeEvent.signedOut) {
        _update(false);
      } else if (data.event == AuthChangeEvent.signedIn) {
        _update(true);
      }
    });
  }

  void _update(bool value) {
    if (_isLoggedIn == value) return;
    _isLoggedIn = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
