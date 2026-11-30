import 'package:json_annotation/json_annotation.dart';
import 'package:myportofolio_mobile/models/experience.dart';

part 'experience_page.g.dart';

/// Satu halaman `PageNumberPagination` DRF dari /api/v1/experiences/ (5 entri per halaman).
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class ExperiencePage {
  const ExperiencePage({required this.count, required this.results, this.next, this.previous});

  factory ExperiencePage.fromJson(Map<String, dynamic> json) => _$ExperiencePageFromJson(json);

  final int count;
  final String? next;
  final String? previous;
  final List<Experience> results;

  bool get hasMore => next != null;
}
