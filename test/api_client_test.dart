import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

import 'experience_fixtures.dart';

void main() {
  late List<http.Request> requests;

  ApiClient apiReplying(http.Response Function(http.Request request) reply) {
    requests = [];
    return ApiClient(
      baseUrl: 'http://api.test',
      client: MockClient((request) async {
        requests.add(request);
        return reply(request);
      }),
    );
  }

  Future<ApiException> apiErrorFrom(Future<Object?> Function() call) async {
    try {
      await call();
    } on ApiException catch (error) {
      return error;
    }
    throw StateError('ApiException tidak dilempar');
  }

  final newExperience = Experience(
    title: 'Asisten Dosen PBP',
    description: 'Membimbing lab mingguan Flutter dan Django.',
    category: 'part-time',
    startedAt: DateTime(2026, 8, 25),
    endedAt: DateTime(2026, 12, 19),
  );

  group('getExperiences', () {
    test('GET publik tanpa token dan membaca halaman berpaginasi', () async {
      final api = apiReplying(
        (_) => jsonBytesResponse(
          experiencePageJson(
            [experienceApiJson()],
            count: 6,
            next: 'http://api.test/api/v1/experiences/?page=2',
          ),
        ),
      );

      final page = await api.getExperiences();

      final request = requests.single;
      expect(request.method, 'GET');
      expect(request.url.toString(), 'http://api.test/api/v1/experiences/');
      expect(request.headers['Accept'], 'application/json');
      expect(request.headers.containsKey('Authorization'), isFalse);
      expect(page.count, 6);
      expect(page.hasMore, isTrue);
      expect(page.results.single.title, 'Asisten Dosen PBP');
      expect(page.results.single.startedAt, DateTime(2026, 8, 25));
      expect(page.results.single.isOngoing, isTrue);
    });

    test('judul dan nomor halaman dikirim sebagai query', () async {
      final api = apiReplying((_) => jsonBytesResponse(experiencePageJson([])));

      final page = await api.getExperiences(title: '  asisten ', page: 2);

      expect(requests.single.url.path, '/api/v1/experiences/');
      expect(requests.single.url.queryParameters, {'title': 'asisten', 'page': '2'});
      expect(page.results, isEmpty);
      expect(page.hasMore, isFalse);
    });

    test('huruf non-ASCII didekode sebagai UTF-8 walau header tanpa charset', () async {
      final api = apiReplying(
        (_) => jsonBytesResponse(
          experiencePageJson([experienceApiJson(title: 'Riset NLP – Bahasa Indonesia')]),
        ),
      );

      final page = await api.getExperiences();

      expect(page.results.single.title, 'Riset NLP – Bahasa Indonesia');
    });
  });

  group('createExperience', () {
    test('POST dengan token dan body tanpa field read-only', () async {
      final api = apiReplying(
        (_) => jsonBytesResponse(experienceApiJson(endedAt: '2026-12-19'), 201),
      );

      final created = await api.createExperience(newExperience, token: 'abc123');

      final request = requests.single;
      expect(request.method, 'POST');
      expect(request.url.toString(), 'http://api.test/api/v1/experiences/');
      expect(request.headers['Authorization'], 'Token abc123');
      expect(request.headers['Content-Type'], startsWith('application/json'));
      expect(jsonDecode(request.body), {
        'title': 'Asisten Dosen PBP',
        'description': 'Membimbing lab mingguan Flutter dan Django.',
        'category': 'part-time',
        'thumbnail': null,
        'started_at': '2026-08-25',
        'ended_at': '2026-12-19',
      });
      expect(created.id, '0b6f7c1e-2d3a-4f5b-8c9d-1e2f3a4b5c6d');
      expect(created.categoryDisplay, 'Part-Time');
    });
  });

  group('error API', () {
    test('401 menjadi ApiException yang dikenali sebagai sesi tidak valid', () async {
      final api = apiReplying((_) => jsonBytesResponse({'detail': 'Invalid token.'}, 401));

      final error = await apiErrorFrom(() => api.createExperience(newExperience, token: 'lama'));

      expect(error.statusCode, 401);
      expect(error.isUnauthorized, isTrue);
    });

    test('403 membawa pesan izin dari server', () async {
      const detail =
          'Hanya pemilik portofolio yang dapat menambah atau menghapus data; '
          'Editor hanya dapat mengubah data.';
      final api = apiReplying((_) => jsonBytesResponse({'detail': detail}, 403));

      final error = await apiErrorFrom(() => api.createExperience(newExperience, token: 'abc'));

      expect(error.statusCode, 403);
      expect(error.isUnauthorized, isFalse);
      expect(error.serverMessage, detail);
    });

    test('400 membawa pesan validasi field pertama', () async {
      final api = apiReplying(
        (_) => jsonBytesResponse({
          'ended_at': ['Tanggal selesai tidak boleh sebelum tanggal mulai.'],
        }, 400),
      );

      final error = await apiErrorFrom(() => api.createExperience(newExperience, token: 'abc'));

      expect(error.statusCode, 400);
      expect(error.serverMessage, 'Tanggal selesai tidak boleh sebelum tanggal mulai.');
    });

    test('halaman error HTML tidak dianggap pesan server', () async {
      final api = apiReplying((_) => http.Response('<h1>Server Error (500)</h1>', 500));

      final error = await apiErrorFrom(() => api.getExperiences());

      expect(error.statusCode, 500);
      expect(error.serverMessage, isNull);
    });
  });

  group('auth', () {
    test('obtainToken mengirim kredensial dan mengembalikan token', () async {
      final api = apiReplying((_) => jsonBytesResponse({'token': 'abc123'}));

      final token = await api.obtainToken('rayyan', 'rahasia');

      expect(token, 'abc123');
      expect(requests.single.url.path, '/api/v1/auth/token/');
      expect(jsonDecode(requests.single.body), {'username': 'rayyan', 'password': 'rahasia'});
      expect(requests.single.headers.containsKey('Authorization'), isFalse);
    });

    test('logout mengirim token di header Authorization', () async {
      final api = apiReplying((_) => http.Response('', 204));

      await api.logout(token: 'abc123');

      expect(requests.single.method, 'POST');
      expect(requests.single.url.path, '/api/v1/auth/logout/');
      expect(requests.single.headers['Authorization'], 'Token abc123');
    });
  });
}
