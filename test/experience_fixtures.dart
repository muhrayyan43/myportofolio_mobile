import 'dart:convert';

import 'package:http/http.dart' as http;

/// Satu entri seperti keluaran `ExperienceSerializer` di Django.
Map<String, Object?> experienceApiJson({
  String id = '0b6f7c1e-2d3a-4f5b-8c9d-1e2f3a4b5c6d',
  String title = 'Asisten Dosen PBP',
  String description = 'Membimbing lab mingguan Flutter dan Django.',
  String category = 'part-time',
  String categoryDisplay = 'Part-Time',
  String? thumbnail,
  String startedAt = '2026-08-25',
  String? endedAt,
  int starCount = 0,
  bool isStarred = false,
}) => {
  'id': id,
  'title': title,
  'description': description,
  'category': category,
  'category_display': categoryDisplay,
  'thumbnail': thumbnail,
  'started_at': startedAt,
  'ended_at': endedAt,
  'is_ongoing': endedAt == null,
  'created_at': '2026-11-24T01:51:05.123456Z',
  'updated_at': '2026-11-25T08:00:00Z',
  'star_count': starCount,
  'is_starred': isStarred,
};

/// Bentuk respons `PageNumberPagination` DRF.
Map<String, Object?> experiencePageJson(
  List<Map<String, Object?>> results, {
  int? count,
  String? next,
}) => {'count': count ?? results.length, 'next': next, 'previous': null, 'results': results};

/// Seperti DRF: body UTF-8 tanpa charset di header.
http.Response jsonBytesResponse(Object? body, [int statusCode = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), statusCode);
