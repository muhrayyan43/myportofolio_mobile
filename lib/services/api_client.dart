import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:myportofolio_mobile/config.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/models/experience_page.dart';
import 'package:myportofolio_mobile/models/project.dart';

/// Dilempar ketika API membalas dengan status di luar 2xx.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;
  bool get isUnauthorized => statusCode == 401;

  /// Pesan pertama dari body error DRF: `{"detail": "..."}` atau `{"field": ["..."]}`.
  /// `null` kalau body bukan JSON, misalnya halaman debug HTML saat error 500.
  String? get serverMessage {
    try {
      final decoded = jsonDecode(message);
      if (decoded is Map<String, dynamic>) {
        for (final value in decoded.values) {
          if (value is String) {
            return value;
          }
          if (value is List && value.isNotEmpty) {
            final first = value.first;
            if (first is String) {
              return first;
            }
          }
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Klien HTTP untuk REST API Django MyPortfolio.
class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = apiBaseUrl}) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path, [Map<String, String> query = const {}]) {
    final uri = Uri.parse('$baseUrl$path');
    return query.isEmpty ? uri : uri.replace(queryParameters: query);
  }

  /// Header bersama. Kuncinya string biasa, bukan `HttpHeaders` dari
  /// `dart:io`, supaya aplikasi tetap bisa di-build untuk Flutter Web.
  Map<String, String> _headers({String? token, bool hasBody = false}) => {
    'Accept': 'application/json',
    if (hasBody) 'Content-Type': 'application/json; charset=UTF-8',
    if (token != null) 'Authorization': 'Token $token',
  };

  /// GET /api/v1/projects/ (publik, tanpa token).
  Future<List<Project>> getProjects() async {
    final response = await _client.get(_uri('/api/v1/projects/'), headers: _headers());
    _ensureSuccess(response);
    final decoded = _decode(response) as List<dynamic>;
    return decoded.map((item) => Project.fromJson(item as Map<String, dynamic>)).toList();
  }

  /// POST /api/v1/projects/. Backend hanya mengizinkan owner.
  Future<Project> createProject(Project project, {required String token}) async {
    final response = await _client.post(
      _uri('/api/v1/projects/'),
      headers: _headers(token: token, hasBody: true),
      body: jsonEncode(project.toJson()),
    );
    _ensureSuccess(response);
    return Project.fromJson(_decode(response) as Map<String, dynamic>);
  }

  /// GET /api/v1/experiences/ (publik, berpaginasi). Halaman berikutnya diminta lewat [page],
  /// bukan URL `next`, karena di balik proxy PWS DRF bisa menulis `next` sebagai http://.
  Future<ExperiencePage> getExperiences({String? title, int page = 1}) async {
    final query = <String, String>{
      if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
      if (page > 1) 'page': '$page',
    };
    final response = await _client.get(_uri('/api/v1/experiences/', query), headers: _headers());
    _ensureSuccess(response);
    return ExperiencePage.fromJson(_decode(response) as Map<String, dynamic>);
  }

  /// POST /api/v1/experiences/. Backend hanya mengizinkan owner (superuser).
  Future<Experience> createExperience(Experience experience, {required String token}) async {
    final response = await _client.post(
      _uri('/api/v1/experiences/'),
      headers: _headers(token: token, hasBody: true),
      body: jsonEncode(experience.toJson()),
    );
    _ensureSuccess(response);
    return Experience.fromJson(_decode(response) as Map<String, dynamic>);
  }

  /// POST /api/v1/auth/token/. Mengembalikan token untuk header Authorization.
  Future<String> obtainToken(String username, String password) async {
    final response = await _client.post(
      _uri('/api/v1/auth/token/'),
      headers: _headers(hasBody: true),
      body: jsonEncode({'username': username, 'password': password}),
    );
    _ensureSuccess(response);
    final decoded = _decode(response) as Map<String, dynamic>;
    return decoded['token'] as String;
  }

  /// POST /api/v1/auth/logout/. Server menghapus token, jadi token itu
  /// langsung ditolak (401) kalau dipakai lagi.
  Future<void> logout({required String token}) async {
    final response = await _client.post(
      _uri('/api/v1/auth/logout/'),
      headers: _headers(token: token),
    );
    _ensureSuccess(response);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw ApiException(response.statusCode, _bodyText(response));
  }

  /// DRF tidak menulis charset di header Content-Type, sehingga
  /// `response.body` bisa salah membaca huruf non-ASCII. Karena itu byte-nya
  /// didekode sebagai UTF-8 secara eksplisit.
  String _bodyText(http.Response response) => utf8.decode(response.bodyBytes, allowMalformed: true);

  Object? _decode(http.Response response) => jsonDecode(_bodyText(response));
}
