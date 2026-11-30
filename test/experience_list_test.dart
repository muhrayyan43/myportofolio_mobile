import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/screens/experience_detail.dart';
import 'package:myportofolio_mobile/screens/experience_list.dart';

import 'experience_fixtures.dart';
import 'test_helpers.dart';

final firstPage = experiencePageJson([
  experienceApiJson(),
  experienceApiJson(
    id: 'b2',
    title: 'Staff MDC @ FUKI',
    category: 'volunteer',
    categoryDisplay: 'Volunteer',
    startedAt: '2025-01-01',
    endedAt: '2025-12-31',
  ),
]);

void main() {
  testWidgets('kartu Lihat Experience memuat daftar dari API publik tanpa login', (tester) async {
    final requests = <http.Request>[];
    await pumpApp(
      tester,
      token: null,
      apiClient: fakeApiClient((request) async {
        requests.add(request);
        return jsonBytesResponse(firstPage);
      }),
    );
    await tapAction(tester, 'Lihat Experience');

    expect(find.byType(ExperienceListScreen), findsOneWidget);
    expect(requests.single.url.path, '/api/v1/experiences/');
    expect(requests.single.headers.containsKey('Authorization'), isFalse);
    expect(find.text('Asisten Dosen PBP'), findsOneWidget);
    expect(find.text('Part-Time · 25 Agustus 2026 – Masih berlangsung'), findsOneWidget);
    expect(find.text('Staff MDC @ FUKI'), findsOneWidget);
    expect(find.text('Volunteer · 1 Januari 2025 – 31 Desember 2025'), findsOneWidget);
  });

  testWidgets('menampilkan loading selama request berjalan', (tester) async {
    final response = Completer<http.Response>();
    await pumpScreen(
      tester,
      const ExperienceListScreen(),
      apiClient: fakeApiClient((_) => response.future),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    response.complete(jsonBytesResponse(firstPage));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Asisten Dosen PBP'), findsOneWidget);
  });

  testWidgets('daftar kosong menampilkan pesan', (tester) async {
    await pumpScreen(tester, const ExperienceListScreen());
    await tester.pumpAndSettle();

    expect(find.text('Belum ada experience.'), findsOneWidget);
  });

  testWidgets('gagal terhubung menampilkan pesan dan Coba lagi memuat ulang', (tester) async {
    var calls = 0;
    await pumpScreen(
      tester,
      const ExperienceListScreen(),
      apiClient: fakeApiClient((_) async {
        calls++;
        if (calls == 1) {
          throw http.ClientException('Connection refused');
        }
        return jsonBytesResponse(firstPage);
      }),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat experience.'), findsOneWidget);
    expect(find.text('Periksa koneksi atau alamat API, lalu coba lagi.'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('Asisten Dosen PBP'), findsOneWidget);
  });

  testWidgets('error server menampilkan status tanpa isi halaman error', (tester) async {
    await pumpScreen(
      tester,
      const ExperienceListScreen(),
      apiClient: fakeApiClient((_) async => http.Response('<h1>Server Error</h1>', 500)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Server membalas status 500. Coba lagi sebentar lagi.'), findsOneWidget);
    expect(find.textContaining('Server Error'), findsNothing);
  });

  testWidgets('tarik ke bawah memuat ulang daftar', (tester) async {
    var calls = 0;
    await pumpScreen(
      tester,
      const ExperienceListScreen(),
      apiClient: fakeApiClient((_) async {
        calls++;
        return jsonBytesResponse(firstPage);
      }),
    );
    await tester.pumpAndSettle();

    await tester.fling(find.text('Asisten Dosen PBP'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(calls, 2);
  });

  testWidgets('Muat lebih banyak meminta halaman berikutnya dan menambahkannya', (tester) async {
    final pages = <String?>[];
    await pumpScreen(
      tester,
      const ExperienceListScreen(),
      apiClient: fakeApiClient((request) async {
        final page = request.url.queryParameters['page'];
        pages.add(page);
        if (page == '2') {
          return jsonBytesResponse(
            experiencePageJson([experienceApiJson(id: 'c3', title: 'Riset NLP')], count: 3),
          );
        }
        return jsonBytesResponse(
          experiencePageJson(
            [experienceApiJson()],
            count: 3,
            next: 'http://api.test/api/v1/experiences/?page=2',
          ),
        );
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('Riset NLP'), findsNothing);

    await tester.tap(find.text('Muat lebih banyak'));
    await tester.pumpAndSettle();

    expect(pages, [null, '2']);
    expect(find.text('Asisten Dosen PBP'), findsOneWidget);
    expect(find.text('Riset NLP'), findsOneWidget);
    expect(find.text('Muat lebih banyak'), findsNothing);
  });

  testWidgets('menekan entri membuka detail Experience', (tester) async {
    await pumpScreen(
      tester,
      const ExperienceListScreen(),
      apiClient: fakeApiClient((_) async => jsonBytesResponse(firstPage)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Staff MDC @ FUKI'));
    await tester.pumpAndSettle();

    expect(find.byType(ExperienceDetailScreen), findsOneWidget);
    expect(find.text('31 Desember 2025'), findsOneWidget);
  });
}
