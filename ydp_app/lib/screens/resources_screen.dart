import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/course_service.dart';
import '../services/extra_service.dart';
import '../theme.dart';
import '../widgets.dart';

const _cats = [
  ('all', 'Бүгд', '📁'),
  ('document', 'Документ', '📄'),
  ('video', 'Видео', '🎬'),
  ('link', 'Линк', '🔗'),
];

class ResourcesScreen extends StatefulWidget {
  const ResourcesScreen({super.key});
  @override
  State<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends State<ResourcesScreen> {
  String _filter = 'all';
  late Future<List<DbRow>> _f = Svc.resources('all');

  void _reload() => setState(() => _f = Svc.resources(_filter));

  Future<void> _add() async {
    final t = TextEditingController(), link = TextEditingController();
    String cat = 'document';
    PlatformFile? file;
    bool busy = false;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Шинэ материал'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: t, decoration: const InputDecoration(labelText: 'Нэр')),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                children: _cats
                    .where((c) => c.$1 != 'all')
                    .map((c) => ChoiceChip(
                          label: Text('${c.$3} ${c.$2}'),
                          selected: cat == c.$1,
                          onSelected: (_) => set(() => cat = c.$1),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 10),
              if (cat == 'link')
                TextField(controller: link, keyboardType: TextInputType.url,
                    decoration: const InputDecoration(labelText: 'https://...'))
              else
                OutlinedButton.icon(
                  icon: const Icon(Icons.attach_file),
                  label: Text(file?.name ?? 'Файл сонгох'),
                  onPressed: () async {
                    final r = await FilePicker.platform.pickFiles(withData: true);
                    if (r != null) set(() => file = r.files.first);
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
                      String url;
                      if (cat == 'link') {
                        if (link.text.trim().isEmpty) { snack(context, 'Линк оруулна уу.'); return; }
                        url = link.text.trim();
                      } else if (file == null) {
                        snack(context, 'Файл сонгоно уу.');
                        return;
                      } else {
                        url = '';
                      }
                      set(() => busy = true);
                      try {
                        if (cat != 'link') {
                          url = await CourseService.upload('course-files',
                              'resources/${DateTime.now().millisecondsSinceEpoch}.${file!.extension}', file!);
                        }
                        await Svc.addResource(t.text.trim(), url, cat);
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        set(() => busy = false);
                        if (mounted) snack(context, 'Алдаа: $e');
                      }
                    },
              child: Text(busy ? '...' : 'Нэмэх'),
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
              backgroundColor: kOrange, foregroundColor: Colors.white,
              onPressed: _add, icon: const Icon(Icons.add), label: const Text('Нэмэх'))
          : null,
      body: Column(children: [
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            children: _cats.map((c) {
              final active = _filter == c.$1;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('${c.$3} ${c.$2}',
                      style: TextStyle(fontWeight: FontWeight.bold, color: active ? Colors.white : null)),
                  selected: active,
                  selectedColor: kTeal,
                  showCheckmark: false,
                  onSelected: (_) {
                    _filter = c.$1;
                    _reload();
                  },
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async { _reload(); await _f; },
            child: FutureBuilder<List<DbRow>>(
              future: _f,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) return ListView(children: [Padding(padding: const EdgeInsets.all(24), child: Text('Алдаа: ${snap.error}'))]);
                final list = snap.data!;
                if (list.isEmpty) {
                  return ListView(children: const [
                    SizedBox(height: 100),
                    Center(child: Text('📁', style: TextStyle(fontSize: 48))),
                    SizedBox(height: 8),
                    Center(child: Text('Материал байхгүй', style: TextStyle(fontWeight: FontWeight.bold))),
                  ]);
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final r = list[i];
                    final icon = _cats.where((c) => c.$1 == r['category']).firstOrNull?.$3 ?? '📁';
                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: Colors.grey.shade300, width: 2),
                      ),
                      child: ListTile(
                        leading: Text(icon, style: const TextStyle(fontSize: 26)),
                        title: Text(r['title'], maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(DateFormat('yyyy.MM.dd')
                            .format(DateTime.parse(r['created_at']).toLocal())),
                        onTap: () => openUrl(r['file_url']),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          pill(r['category'] == 'link' ? 'Нээх' : 'Татах', kTeal),
                          if (staff)
                            IconButton(
                              icon: Icon(Icons.close, color: Colors.red.shade300),
                              onPressed: () async {
                                if (!await confirmDialog(context, 'Устгах уу?')) return;
                                await Svc.deleteResource(r['id']);
                                _reload();
                              },
                            ),
                        ]),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ]),
    );
  }
}