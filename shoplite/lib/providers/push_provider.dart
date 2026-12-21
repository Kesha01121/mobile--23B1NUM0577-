// Лаборатори 6 — Даалгавар E3.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/firebase/push_messaging.dart';

/// Push мэдэгдэл (FCM) — зөвшөөрөл, токен, ирсэн мэдэгдлүүд.
///
/// - [init]: зөвшөөрөл асууж, токен авч, мэдэгдлийн stream-үүдийг сонсоно.
/// - [bindUser]: нэвтэрсэн хэрэглэгчийн баримтад токеныг хадгална.
/// - Foreground мэдэгдэл → [onForeground] (апп SnackBar харуулна).
/// - Мэдэгдэл дарж нээсэн → [onOpen]-д замыг дамжуулна (router.go).
class PushProvider extends ChangeNotifier {
  PushProvider(this._messaging, this._tokens, {this.onForeground, this.onOpen});

  final PushMessaging? _messaging;
  final PushTokenRepository? _tokens;
  void Function(PushMessage message)? onForeground;
  void Function(String route)? onOpen;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  bool _initialized = false;
  bool _permissionGranted = false;
  String? _token;
  String? _uid;
  PushMessage? _lastMessage;

  bool get isAvailable => _messaging != null;
  bool get permissionGranted => _permissionGranted;
  String? get token => _token;
  PushMessage? get lastMessage => _lastMessage;

  Future<void> init() async {
    final messaging = _messaging;
    if (messaging == null || _initialized) return;
    _initialized = true;

    // TODO E3.
    // 1) _permissionGranted = await messaging.requestPermission();
    // 2) _token = await messaging.getToken(); notifyListeners(); await _saveToken();
    // 3) _subscriptions-д нэмж сонсох:
    //    - messaging.onTokenRefresh → _token шинэчилж, notifyListeners(), _saveToken()
    //    - messaging.onMessage      → _lastMessage = m; notifyListeners(); onForeground?.call(m)
    //    - messaging.onMessageOpenedApp → _open
    // 4) await messaging.getInitialMessage() null биш бол _open(тэр)
    _permissionGranted = await messaging.requestPermission();
    _token = await messaging.getToken();
    notifyListeners();
    await _saveToken();

    _subscriptions
      ..add(messaging.onTokenRefresh.listen((t) {
        _token = t;
        notifyListeners();
        _saveToken();
      }))
      ..add(messaging.onMessage.listen((m) {
        _lastMessage = m;
        notifyListeners();
        onForeground?.call(m);
      }))
      ..add(messaging.onMessageOpenedApp.listen(_open));

    final initial = await messaging.getInitialMessage();
    if (initial != null) _open(initial);
  }

  /// Хэрэглэгч солигдоход дуудна. Гарсан бол хуучин хэрэглэгчээс токеныг хасна —
  /// эс бөгөөс өөр хүн энэ утсанд нэвтэрсэн ч өмнөх хүний мэдэгдэл ирнэ.
  Future<void> bindUser(String? uid) async {
    if (uid == _uid) return;
    // TODO E3. Өмнөх uid байсан бол түүнээс токеныг хасна (_tokens?.remove(previous, token)),
    // дараа нь _uid = uid; await _saveToken();
    final previous = _uid;
    final token = _token;
    if (previous != null && token != null) await _tokens?.remove(previous, token);
    _uid = uid;
    await _saveToken();
  }

  void _open(PushMessage m) {
    _lastMessage = m;
    notifyListeners();
    final route = m.route;
    if (route != null) onOpen?.call(route);
  }

  Future<void> _saveToken() async {
    final uid = _uid;
    final token = _token;
    if (uid != null && token != null) await _tokens?.save(uid, token);
  }

  @override
  void dispose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    super.dispose();
  }
}
