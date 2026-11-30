import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/models/experience_category.dart';
import 'package:myportofolio_mobile/screens/menu.dart';
import 'package:myportofolio_mobile/utils/date_format.dart';
import 'package:myportofolio_mobile/widgets/thumbnail_preview.dart';

class ExperienceDetailScreen extends StatelessWidget {
  const ExperienceDetailScreen({required this.experience, super.key});

  final Experience experience;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final thumbnail = experience.thumbnail;
    final endedAt = experience.endedAt;
    final category = experience.categoryDisplay.isEmpty
        ? experienceCategoryLabel(experience.category)
        : experience.categoryDisplay;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Experience')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (thumbnail == null || thumbnail.isEmpty)
                      const _NoThumbnail()
                    else
                      ThumbnailPreview(url: thumbnail, size: 160),
                    const SizedBox(height: 16),
                    Text(experience.title, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(label: Text(category)),
                        Chip(label: Text(experience.isOngoing ? 'Sedang berjalan' : 'Selesai')),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(experience.description, style: theme.textTheme.bodyLarge),
                    const SizedBox(height: 16),
                    _Section(
                      label: 'Tanggal mulai',
                      child: Text(formatIndonesianDate(experience.startedAt)),
                    ),
                    _Section(
                      label: 'Tanggal selesai',
                      child: Text(
                        endedAt == null ? 'Masih berlangsung' : formatIndonesianDate(endedAt),
                      ),
                    ),
                    _Section(label: 'Star', child: Text(_starSummary())),
                    _Section(label: 'Dibuat', child: Text(_formatTimestamp(experience.createdAt))),
                    _Section(
                      label: 'Terakhir diperbarui',
                      child: Text(_formatTimestamp(experience.updatedAt)),
                    ),
                    _Section(label: 'ID', child: SelectableText(experience.id ?? '-')),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _starSummary() {
    if (experience.starCount == 0) return 'Belum ada star.';
    final mine = experience.isStarred ? ' · termasuk dari kamu' : '';
    return '${experience.starCount} star$mine';
  }
}

String _formatTimestamp(DateTime? value) {
  return value == null ? '-' : formatIndonesianDate(value.toLocal());
}

class _NoThumbnail extends StatelessWidget {
  const _NoThumbnail();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: 160,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.image_not_supported_outlined, size: 40, color: colorScheme.outline),
                const SizedBox(height: 4),
                Text('Tidak ada thumbnail', style: TextStyle(color: colorScheme.outline)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}
