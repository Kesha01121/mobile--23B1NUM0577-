// Лаборатори 6 — Даалгавар E1–E2. FCM.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Push мэдэгдлийн энгийн загвар — FCM-ийн RemoteMessage-ээс хамааралгүй,
/// тиймээс тестэд шууд үүсгэж болно.
class PushMessage {
  const PushMessage({this.title, this.body, this.data = const {}});

  final String? title;
  final String? body;
  final Map<String, dynamic> data;

  factory PushMessage.fromRemote(RemoteMessage m) => PushMessage(
        title: m.notification?.title,
        body: m.notification?.body,
        data: m.data,
      );

  /// Мэдэгдэл дарахад нээх дэлгэц.
  String? get route => routeFromData(data);
}

/// Мэдэгдлийн `data`-аас аппын зам гаргана.
///
/// - `{"route": "/orders"}` → `/orders` (зөвшөөрөгдсөн замууд л)
/// - `{"productId": "12"}`  → `/product/12`
/// - бусад үед null
///
/// Мэдэгдлийн өгөгдөл гаднаас ирдэг тул шалгахгүйгээр router.go() руу
/// дамжуулж болохгүй.
String? routeFromData(Map<String, dynamic> data) {
  // TODO E1.
  // 1) data['route'] нь String бөгөөд дараах замын нэг бол түүнийг буцаа:
  //    '/', '/catalog', '/cart', '/profile', '/orders', '/favorites', '/account'
  //    эсвэл RegExp(r'^/product/\d+$')-д таарах
  // 2) Үгүй бол data['productId'] (String эсвэл int) → эерэг бүхэл тоо бол '/product/<id>'
  //    Санаа: int.tryParse('${data['productId'] ?? ''}')
  // 3) Бусад үед null
  const allowed = {'/', '/catalog', '/cart', '/profile', '/orders', '/favorites', '/account'};
  final route = data['route'];
  if (route is String && (allowed.contains(route) || RegExp(r'^/product/\d+$').hasMatch(route))) {
    return route;
  }
  final id = int.tryParse('${data['productId'] ?? ''}');
  if (id != null && id > 0) return '/product/$id';
  return null;
}

/// Push мэдэгдлийн эх үүсвэр. Бодит апп [FirebasePushMessaging],
/// тест хуурамч (fake) хэрэгжүүлэлт ашиглана.
abstract interface class PushMessaging {
  Future<bool> requestPermission();
  Future<String?> getToken();
  Stream<String> get onTokenRefresh;

  /// Апп нээлттэй (foreground) үед ирсэн мэдэгдэл.
  Stream<PushMessage> get onMessage;

  /// Background-д байхад мэдэгдэл дарж аппыг нээсэн.
  Stream<PushMessage> get onMessageOpenedApp;

  /// Апп бүрэн хаалттай байхад мэдэгдэл дарж нээсэн бол тэр мэдэгдэл.
  Future<PushMessage?> getInitialMessage();
}

class FirebasePushMessaging implements PushMessaging {
  FirebasePushMessaging([FirebaseMessaging? messaging]) : _fcm = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _fcm;

  @override
  Future<bool> requestPermission() async {
    // Android 13+ (POST_NOTIFICATIONS), iOS дээр системийн цонх гарна.
    final settings = await _fcm.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  // firebase_messaging 17-д getToken / onTokenRefresh-ийг шинэ FID API
  // (register() + onRegistered)-ээр солихоор deprecated болгосон. Console-ийн
  // «Send test message» FCM токеноор ажилладаг тул энд токеныг хэрэглэв.
  @override
  // ignore: deprecated_member_use
  Future<String?> getToken() => _fcm.getToken();

  @override
  // ignore: deprecated_member_use
  Stream<String> get onTokenRefresh => _fcm.onTokenRefresh;

  @override
  Stream<PushMessage> get onMessage => FirebaseMessaging.onMessage.map(PushMessage.fromRemote);

  @override
  Stream<PushMessage> get onMessageOpenedApp => FirebaseMessaging.onMessageOpenedApp.map(PushMessage.fromRemote);

  @override
  Future<PushMessage?> getInitialMessage() async {
    final m = await _fcm.getInitialMessage();
    return m == null ? null : PushMessage.fromRemote(m);
  }
}

/// Төхөөрөмжийн FCM токеныг хэрэглэгчийн баримтад хадгална:
///
///   users/{uid} { fcmTokens: [..], tokensUpdatedAt }
///
/// Нэг хэрэглэгч олон төхөөрөмжтэй байж болох тул массив (arrayUnion).
/// Сервер (Cloud Functions / Console) энэ токенуудаар мэдэгдэл илгээнэ.
class PushTokenRepository {
  PushTokenRepository(this._db);

  // ignore: unused_field
  final FirebaseFirestore _db;

  /// TODO E2. _db.collection('users').doc(uid).set({...}, SetOptions(merge: true)):
  ///   'fcmTokens': FieldValue.arrayUnion([token]), 'tokensUpdatedAt': FieldValue.serverTimestamp()
  Future<void> save(String uid, String token) => _db.collection('users').doc(uid).set({
        'fcmTokens': FieldValue.arrayUnion([token]),
        'tokensUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  /// TODO E2. Мөн адил, гэхдээ 'fcmTokens': FieldValue.arrayRemove([token])
  Future<void> remove(String uid, String token) => _db.collection('users').doc(uid).set({
        'fcmTokens': FieldValue.arrayRemove([token]),
        'tokensUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
}
