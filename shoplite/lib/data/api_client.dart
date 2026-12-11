// Лаборатори 4 — Даалгавар C1. uri(), get(), post(), _headers() бэлэн; _send()-ийг бичнэ.

// ignore_for_file: unused_import
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

const dummyJsonBaseUrl = 'https://dummyjson.com';

/// Сүлжээ / серверийн алдааг нэг төрөлд хувиргана — UI зөвхөн [message]-ийг харуулна.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// http.Client-ийн нимгэн бүрхүүл: URL угсрах, timeout, status code, JSON.
/// Repository бүр үүнийг ашиглана; тестэд http.Client-ийн оронд MockClient өгнө.
class ApiClient {
  ApiClient({
    http.Client? client,
    this.baseUrl = dummyJsonBaseUrl,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;
  final Duration timeout;

  Uri uri(String path, [Map<String, Object?> query = const {}]) {
    final params = {
      for (final e in query.entries)
        if (e.value != null) e.key: '${e.value}',
    };
    return Uri.parse('$baseUrl$path').replace(queryParameters: params.isEmpty ? null : params);
  }

  Future<dynamic> get(String path, {Map<String, Object?> query = const {}, String? token}) {
    return _send(() => _client.get(uri(path, query), headers: _headers(token)));
  }

  Future<dynamic> post(String path, {required Map<String, Object?> body, String? token}) {
    return _send(() => _client.post(
          uri(path),
          headers: {..._headers(token), 'Content-Type': 'application/json'},
          body: jsonEncode(body),
        ));
  }

  Map<String, String> _headers(String? token) => {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  /// C1. Хүсэлтийг илгээж, хариуг JSON болгож буцаана. Бүх алдааг ApiException болгоно:
  ///  1) `await request().timeout(timeout)` — TimeoutException бол
  ///     ApiException('Сервер хариу өгсөнгүй. Дахин оролдоно уу.')
  ///  2) http.ClientException (сүлжээгүй) бол ApiException('Интернэт холболтоо шалгана уу.')
  ///  3) body хоосон бол null, үгүй бол jsonDecode(response.body)
  ///  4) statusCode 200–299 бол body-г буцаана
  ///  5) Бусад үед: серверийн {"message": "..."} байвал түүнийг, үгүй бол
  ///     'Алдаа гарлаа (<code>)' мессежтэй ApiException(..., statusCode: response.statusCode)
  Future<dynamic> _send(Future<http.Response> Function() request) async {
    // TODO C1
    final http.Response response;
    try {
      response = await request().timeout(timeout);
    } on TimeoutException {
      throw const ApiException('Сервер хариу өгсөнгүй. Дахин оролдоно уу.');
    } on http.ClientException {
      throw const ApiException('Интернэт холболтоо шалгана уу.');
    }

    final code = response.statusCode;
    final body = response.body.isEmpty ? null : jsonDecode(response.body);
    if (code >= 200 && code < 300) return body;

    final serverMessage = body is Map ? body['message'] : null;
    throw ApiException(
      serverMessage is String ? serverMessage : 'Алдаа гарлаа ($code)',
      statusCode: code,
    );
  }
}
