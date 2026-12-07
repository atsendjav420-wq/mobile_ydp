import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/course_service.dart';
import '../theme.dart';
import '../widgets.dart';
import 'course_screen.dart';

class TopicsScreen extends StatefulWidget {
  const TopicsScreen({super.key});
  @override
  State<TopicsScreen> createState() => _TopicsScreenState();
}

class _TopicsScreenState extends State<TopicsScreen> {
  late Future<List<Map<String, dynamic>>> _f;

  @override
  void initState() {
    super.initState();
    _f = _load();
  }

  Future<List<Map<String, dynamic>>> _load() =>
      CourseService.coursesWithProgress(context.read<AuthService>().profile!.id);

  void _reload() => setState(() => _f = _load());

  Future<void> _create() async {
    final t = TextEditingController(), d = TextEditingController();
    PlatformFile? cover;
    bool busy = false;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Шинэ хичээл'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: t, decoration: const InputDecoration(labelText: 'Хичээлийн нэр')),
              TextField(controller: d, maxLines: 3, decoration: const InputDecoration(labelText: 'Тайлбар (заавал биш)')),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.image_outlined),
                label: Text(cover?.name ?? 'Нүүр зураг сонгох'),
                onPressed: () async {
                  final r = await FilePicker.platform
                      .pickFiles(type: FileType.image, withData: true);
                  if (r != null) set(() => cover = r.files.first);
                },
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Болих')),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (t.text.trim().isEmpty) return;
                      set(() => busy = true);
                      try {
                        String? url;
                        if (cover != null) {
                          url = await CourseService.upload('course-files',
                              'covers/${DateTime.now().millisecondsSinceEpoch}.${cover!.extension}', cover!);
                        }
                        await CourseService.createCourse(
                            t.text.trim(), d.text.trim().isEmpty ? null : d.text.trim(), url);
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        set(() => busy = false);
                        if (context.mounted) snack(context, 'Алдаа: $e');
                      }
                    },
              child: Text(busy ? '...' : 'Үүсгэх'),
            ),
          ],
        ),
      ),
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AuthService>().profile!;
    final staff = p.isFaci || p.isAdmin;

    return Scaffold(
      floatingActionButton: staff
          ? FloatingActionButton.extended(
              backgroundColor: kOrange,
              foregroundColor: Colors.white,
              onPressed: _create,
              icon: const Icon(Icons.add),
              label: const Text('Хичээл нэмэх'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          _reload();
          await _f;
        },
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _f,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return ListView(children: [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Хичээл ачаалахад алдаа гарлаа: ${snap.error}'),
                )
              ]);
            }
            final courses = snap.data!;
            if (courses.isEmpty) {
              return ListView(children: [
                const SizedBox(height: 120),
                const Center(child: Text('📚', style: TextStyle(fontSize: 48))),
                const SizedBox(height: 8),
                const Center(child: Text('Хичээл байхгүй', style: TextStyle(fontWeight: FontWeight.bold))),
              ]);
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: courses.length,
              itemBuilder: (_, i) => _card(courses[i], staff),
            );
          },
        ),
      ),
    );
  }

  Widget _card(Map<String, dynamic> c, bool staff) {
    final count = c['lesson_count'] as int;
    final progress = c['progress'] as int;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade300, width: 2),
      ),
      elevation: 0,
      child: InkWell(
        onTap: () async {
          await Navigator.push(
              context, MaterialPageRoute(builder: (_) => CourseScreen(c['id'])));
          _reload();
        },
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            SizedBox(
              height: 130,
              width: double.infinity,
              child: c['cover_url'] != null
                  ? Image.network(c['cover_url'], fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(color: kTeal))
                  : Container(
                      color: kTeal,
                      alignment: Alignment.center,
                      child: const Text('📚', style: TextStyle(fontSize: 44)),
                    ),
            ),
            if (count > 0)
              Positioned(
                left: 0, right: 0, bottom: 0,
                child: LinearProgressIndicator(
                  value: progress / 100,
                  minHeight: 6,
                  color: kOrange,
                  backgroundColor: Colors.black26,
                ),
              ),
            if (staff)
              Positioned(
                top: 4, right: 4,
                child: IconButton(
                  style: IconButton.styleFrom(backgroundColor: Colors.black45),
                  icon: const Icon(Icons.delete_outline, color: Colors.white, size: 20),
                  onPressed: () async {
                    if (!await confirmDialog(context, 'Энэ хичээлийг бүх агуулгатай нь устгах уу?')) return;
                    await CourseService.deleteCourse(c['id']);
                    _reload();
                  },
                ),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c['title'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              if (c['description'] != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(c['description'], maxLines: 2,
                      overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.grey)),
                ),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('$count хичээл', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                if (count > 0)
                  Text('$progress%',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: kOrange)),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}