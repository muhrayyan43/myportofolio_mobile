import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/models/experience_category.dart';
import 'package:myportofolio_mobile/models/experience_page.dart';
import 'package:myportofolio_mobile/screens/experience_detail.dart';
import 'package:myportofolio_mobile/screens/experience_form.dart';
import 'package:myportofolio_mobile/screens/menu.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/utils/date_format.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:myportofolio_mobile/widgets/status_message.dart';
import 'package:provider/provider.dart';

class ExperienceListScreen extends StatefulWidget {
  const ExperienceListScreen({super.key});

  @override
  State<ExperienceListScreen> createState() => _ExperienceListScreenState();
}

class _ExperienceListScreenState extends State<ExperienceListScreen> {
  late Future<ExperiencePage> _pageFuture;
  int _lastPage = 1;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    // Dibuat di sini, bukan di build, agar rebuild tidak memicu request baru.
    _pageFuture = context.read<ApiClient>().getExperiences();
  }

  void _retry() {
    setState(() {
      _lastPage = 1;
      _pageFuture = context.read<ApiClient>().getExperiences();
    });
  }

  Future<void> _refresh() async {
    final future = context.read<ApiClient>().getExperiences();
    setState(() {
      _lastPage = 1;
      _pageFuture = future;
    });
    await future.catchError((_) => const ExperiencePage(count: 0, results: []));
  }

  /// Form dibuka dari sini dengan `popWhenSaved`, jadi hasil `true` berarti ada entri baru.
  Future<void> _openForm() async {
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ExperienceFormPage(popWhenSaved: true)),
    );
    if (!mounted || !(saved ?? false)) return;
    await _refresh();
  }

  Future<void> _loadMore(ExperiencePage loaded) async {
    final api = context.read<ApiClient>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _isLoadingMore = true;
    });
    try {
      final next = await api.getExperiences(page: _lastPage + 1);
      if (!mounted) return;
      setState(() {
        _lastPage += 1;
        // Future yang sudah selesai: FutureBuilder tetap memegang data lama, jadi tidak berkedip.
        _pageFuture = Future.value(
          ExperiencePage(
            count: next.count,
            next: next.next,
            previous: next.previous,
            results: [...loaded.results, ...next.results],
          ),
        );
      });
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal memuat experience berikutnya. Coba lagi.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Experience')),
      drawer: const LeftDrawer(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: FutureBuilder<ExperiencePage>(
                future: _pageFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return StatusMessage(
                      icon: Icons.cloud_off,
                      title: 'Gagal memuat experience.',
                      subtitle: _loadErrorText(snapshot.error),
                      action: FilledButton(onPressed: _retry, child: const Text('Coba lagi')),
                    );
                  }
                  final page = snapshot.data;
                  if (page == null || page.results.isEmpty) {
                    return const StatusMessage(
                      icon: Icons.work_outline,
                      title: 'Belum ada experience.',
                      subtitle: 'Experience yang ditambahkan akan muncul di sini.',
                    );
                  }
                  final experiences = page.results;
                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: experiences.length + (page.hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      if (index < experiences.length) {
                        return _ExperienceTile(experiences[index]);
                      }
                      return Center(
                        child: _isLoadingMore
                            ? const Padding(
                                padding: EdgeInsets.all(8),
                                child: CircularProgressIndicator(),
                              )
                            : OutlinedButton(
                                onPressed: () => _loadMore(page),
                                child: const Text('Muat lebih banyak'),
                              ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _loadErrorText(Object? error) {
  if (error is ApiException) {
    return 'Server membalas status ${error.statusCode}. Coba lagi sebentar lagi.';
  }
  return 'Periksa koneksi atau alamat API, lalu coba lagi.';
}

class _ExperienceTile extends StatelessWidget {
  const _ExperienceTile(this.experience);

  final Experience experience;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const Icon(Icons.work_outline),
        title: Text(experience.title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          '${experienceCategoryLabel(experience.category)} · '
          '${formatExperiencePeriod(experience.startedAt, experience.endedAt)}',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => ExperienceDetailScreen(experience: experience)),
        ),
      ),
    );
  }
}
