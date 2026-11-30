import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/screens/experience_detail.dart';
import 'package:myportofolio_mobile/widgets/thumbnail_preview.dart';

import 'experience_fixtures.dart';
import 'test_helpers.dart';

void main() {
  testWidgets('menampilkan semua field Experience yang masih berlangsung', (tester) async {
    final experience = Experience.fromJson(experienceApiJson());
    await pumpScreen(tester, ExperienceDetailScreen(experience: experience));

    expect(find.text('Asisten Dosen PBP'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'Part-Time'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'Sedang berjalan'), findsOneWidget);
    expect(find.text('Membimbing lab mingguan Flutter dan Django.'), findsOneWidget);
    expect(find.text('25 Agustus 2026'), findsOneWidget);
    expect(find.text('Masih berlangsung'), findsOneWidget);
    expect(find.text('Belum ada star.'), findsOneWidget);
    expect(find.text('24 November 2026'), findsOneWidget);
    expect(find.text('25 November 2026'), findsOneWidget);
    expect(find.text('0b6f7c1e-2d3a-4f5b-8c9d-1e2f3a4b5c6d'), findsOneWidget);
    expect(find.text('Tidak ada thumbnail'), findsOneWidget);
    expect(find.byType(ThumbnailPreview), findsNothing);
  });

  testWidgets('Experience selesai dengan thumbnail dan star', (tester) async {
    final experience = Experience.fromJson(
      experienceApiJson(
        thumbnail: 'https://example.com/fuki.png',
        startedAt: '2025-01-01',
        endedAt: '2025-12-31',
        starCount: 3,
        isStarred: true,
      ),
    );
    await pumpScreen(tester, ExperienceDetailScreen(experience: experience));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(Chip, 'Selesai'), findsOneWidget);
    expect(find.text('31 Desember 2025'), findsOneWidget);
    expect(find.text('3 star · termasuk dari kamu'), findsOneWidget);
    expect(find.byType(ThumbnailPreview), findsOneWidget);
    expect(find.text('Tidak ada thumbnail'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
