import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/screens/experience_form.dart';
import 'package:myportofolio_mobile/screens/experience_list.dart';
import 'package:myportofolio_mobile/screens/login.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

import 'experience_fixtures.dart';
import 'experience_helpers.dart';
import 'test_helpers.dart';

bool isLoggedIn(WidgetTester tester) {
  return tester.element(find.byType(MaterialApp)).read<AuthState>().isLoggedIn;
}

MockClientHandler replyWith(Object? body, int statusCode) {
  return (_) async => jsonBytesResponse(body, statusCode);
}

/// Membuka form, mengisi field wajib, lalu menekan Simpan dengan server yang membalas [reply].
Future<void> saveRequiredExperience(WidgetTester tester, MockClientHandler reply) async {
  await pumpExperienceForm(tester, apiClient: fakeApiClient(reply));
  await fillRequiredExperience(tester);
  await tapSave(tester);
}

void main() {
  testWidgets('Simpan mengirim POST dengan token lalu menampilkan konfirmasi', (tester) async {
    final requests = <http.Request>[];
    await pumpExperienceForm(
      tester,
      apiClient: fakeApiClient((request) async {
        requests.add(request);
        return jsonBytesResponse(experienceApiJson(), 201);
      }),
    );
    await fillRequiredExperience(tester);
    await selectCategory(tester, 'Research');
    await tapSave(tester);

    final request = requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, '/api/v1/experiences/');
    expect(request.headers['Authorization'], 'Token $testToken');
    expect(jsonDecode(request.body), {
      'title': 'Asisten Dosen PBP',
      'description': 'Membantu tutorial Flutter',
      'category': 'research',
      'thumbnail': null,
      'started_at': '2026-08-05',
      'ended_at': null,
    });
    expect(find.text('Experience berhasil ditambahkan!'), findsOneWidget);
  });

  testWidgets('belum login: Simpan membuka layar login tanpa mengirim request', (tester) async {
    var calls = 0;
    await pumpExperienceForm(
      tester,
      token: null,
      apiClient: fakeApiClient((_) async {
        calls++;
        return jsonBytesResponse(experienceApiJson(), 201);
      }),
    );
    await fillRequiredExperience(tester);
    await tapSave(tester);

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('401 menghapus sesi dan membuka layar login', (tester) async {
    await saveRequiredExperience(tester, replyWith({'detail': 'Invalid token.'}, 401));

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Sesi login berakhir. Silakan login lagi.'), findsOneWidget);
    expect(isLoggedIn(tester), isFalse);
  });

  testWidgets('403 menampilkan pesan izin dari server dan isian tetap ada', (tester) async {
    const detail =
        'Hanya pemilik portofolio yang dapat menambah atau menghapus data; '
        'Editor hanya dapat mengubah data.';
    await saveRequiredExperience(tester, replyWith({'detail': detail}, 403));

    expect(find.text(detail), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(experienceFieldText(tester, titleKey), 'Asisten Dosen PBP');
  });

  testWidgets('400 menampilkan pesan validasi dari server', (tester) async {
    await saveRequiredExperience(
      tester,
      replyWith({
        'title': ['Posisi tidak boleh kosong atau hanya berisi tag HTML.'],
      }, 400),
    );

    expect(find.text('Posisi tidak boleh kosong atau hanya berisi tag HTML.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('server tidak terjangkau menampilkan pesan koneksi', (tester) async {
    await saveRequiredExperience(
      tester,
      (_) async => throw http.ClientException('Connection refused'),
    );

    expect(find.text('Tidak dapat terhubung ke server.'), findsOneWidget);
    expect(experienceFieldText(tester, titleKey), 'Asisten Dosen PBP');
  });

  testWidgets('tombol Simpan nonaktif selama request berjalan', (tester) async {
    final response = Completer<http.Response>();
    var calls = 0;
    await pumpExperienceForm(
      tester,
      apiClient: fakeApiClient((_) {
        calls++;
        return response.future;
      }),
    );
    await fillRequiredExperience(tester);
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pump();
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);

    response.complete(jsonBytesResponse(experienceApiJson(), 201));
    await tester.pumpAndSettle();

    expect(calls, 1);
    expect(find.text('Experience berhasil ditambahkan!'), findsOneWidget);
  });

  testWidgets('Lihat daftar setelah tersimpan membuka daftar Experience', (tester) async {
    await pumpExperienceForm(tester);
    await fillRequiredExperience(tester);
    await tapSave(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Lihat daftar'));
    await tester.pumpAndSettle();

    expect(find.byType(ExperienceListScreen), findsOneWidget);
    expect(find.byType(ExperienceFormPage), findsNothing);
  });

  testWidgets('form dari daftar ditutup dengan hasil true setelah tersimpan', (tester) async {
    bool? result;
    await tester.pumpWidget(
      withProviders(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ExperienceFormPage(today: fakeToday, popWhenSaved: true),
                    ),
                  );
                },
                child: const Text('buka form'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka form'));
    await tester.pumpAndSettle();
    await fillRequiredExperience(tester);
    await tapSave(tester);
    await tester.tap(find.widgetWithText(TextButton, 'OK'));
    await tester.pumpAndSettle();

    expect(result, isTrue);
    expect(find.byType(ExperienceFormPage), findsNothing);
  });

  testWidgets('Tambah di daftar membuka form, dan hasil true memuat ulang daftar', (tester) async {
    var gets = 0;
    await pumpScreen(
      tester,
      const ExperienceListScreen(),
      apiClient: fakeApiClient((_) async {
        gets++;
        return jsonBytesResponse(experiencePageJson(gets == 1 ? [] : [experienceApiJson()]));
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('Belum ada experience.'), findsOneWidget);

    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    expect(find.byType(ExperienceFormPage), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop(true);
    await tester.pumpAndSettle();

    expect(gets, 2);
    expect(find.text('Asisten Dosen PBP'), findsOneWidget);
  });
}
