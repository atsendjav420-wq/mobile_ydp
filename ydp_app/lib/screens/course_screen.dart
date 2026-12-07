import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/course_service.dart';
import '../theme.dart';
import '../widgets.dart';
import 'assignment_screen.dart';
import 'lesson_screen.dart';

typedef _Data = (Map<String, dynamic>, List<Map<String, dynamic>>);

class CourseScreen extends StatefulWidget {
  final String courseId;
  const CourseScreen(this.courseId, {super.key});
  @override
  State<CourseScreen> createState() => _CourseScreenState();
}

class _CourseScreenState extends State<CourseScreen> {
  late Future<_Data> _f;

  @override
  void initState() {
    super.initState();
    _f = _load();
  }

  Future<_Data> _load() async {
    final p = context.read<AuthService>().profile!;
    final d = await CourseService.courseDetail(widget.courseId, p.id);
    var subs = <Map<String, dynamic>>[];
    if (p.isFaci || p.isAdmin) {
      final ids = (d['assignments'] as List).map((a) => a['id'] as String).toList();
      subs = await CourseService.courseSubmissions(ids);
    }
    return (d, subs);
  }

  void _reload() => setState(() => _f = _load());

  Future<void> _run(Future<void> Function() job) async {
    try {
      await job();
      _reload();
    } catch (e) {
      if (mounted) snack(context, 'Алдаа: $e');
    }
  }

  // ---------- Хичээл нэмэх ----------
  Future<void> _addLesson(int nextOrder) async {
    final t = TextEditingController(), c = TextEditingController();
    final o = TextEditingController(text: '$nextOrder');
    PlatformFile? file;
    bool busy = false;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Шинэ хичээл'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: o, keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Дараалал')),
              TextField(controller: t, decoration: const InputDecoration(labelText: 'Гарчиг')),
              TextField(controller: c, maxLines: 6,
                  decoration: const InputDecoration(labelText: 'Агуулга (Markdown)')),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.attach_file),
                label: Text(file?.name ?? 'Файл хавсаргах'),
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
                      if (t.text.trim().isEmpty || c.text.trim().isEmpty) return;
                      set(() => busy = true);
                      try {
                        String? url;
                        if (file != null) {
                          url = await CourseService.upload('course-files',
                              'lessons/${widget.courseId}/${DateTime.now().millisecondsSinceEpoch}.${file!.extension}', file!);
                        }
                        await CourseService.addLesson(widget.courseId, t.text.trim(),
                            c.text.trim(), url, int.tryParse(o.text) ?? nextOrder);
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

  // ---------- Даалгавар нэмэх ----------
  Future<void> _addAssignment() async {
    final t = TextEditingController(), d = TextEditingController();
    DateTime? due;
    bool busy = false;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Шинэ даалгавар'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: t, decoration: const InputDecoration(labelText: 'Даалгаврын нэр')),
              TextField(controller: d, maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Тайлбар (заавал биш)')),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text(due == null ? 'Хугацаа сонгох' : DateFormat('yyyy.MM.dd').format(due!)),
                onPressed: () async {
                  final r = await showDatePicker(
                    context: ctx,
                    initialDate: DateTime.now().add(const Duration(days: 7)),
                    firstDate: DateTime.now().subtract(const Duration(days: 1)),
                    lastDate: DateTime.now().add(const Duration(days: 730)),
                  );
                  if (r != null) set(() => due = r);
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
                        await CourseService.addAssignment(widget.courseId, t.text.trim(),
                            d.text.trim().isEmpty ? null : d.text.trim(), due);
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

  // ---------- Дүн өгөх ----------
  Future<void> _grade(String subId) async {
    final g = TextEditingController(), f = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Дүн өгөх'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: g, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Дүн (0-100)')),
          TextField(controller: f, decoration: const InputDecoration(labelText: 'Тайлбар')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Болих')),
          FilledButton(
            onPressed: () async {
              final v = int.tryParse(g.text);
              if (v == null) return;
              await CourseService.grade(subId, v, f.text.trim().isEmpty ? null : f.text.trim());
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Хадгалах'),
          ),
        ],
      ),
    );
    _reload();
  }

  // ---------- UI ----------
  Widget _title(String text, {Widget? action}) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 8),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          if (action != null) action,
        ]),
      );

  Widget _empty(String text) => Container(
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300, width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(text, style: const TextStyle(color: Colors.grey)),
      );

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AuthService>().profile!;
    final staff = p.isFaci || p.isAdmin;

    return FutureBuilder<_Data>(
      future: _f,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
        }
        if (snap.hasError) {
          return Scaffold(appBar: AppBar(), body: Center(child: Text('Алдаа: ${snap.error}')));
        }
        final (d, subs) = snap.data!;
        final course = d['course'] as Map<String, dynamic>;
        final lessons = List<Map<String, dynamic>>.from(d['lessons']);
        final assignments = List<Map<String, dynamic>>.from(d['assignments']);
        final done = lessons.where((l) => l['completed'] == true).length;
        final progress = lessons.isEmpty ? 0 : (done * 100 / lessons.length).round();

        return Scaffold(
          appBar: AppBar(title: Text(course['title'], style: const TextStyle(fontSize: 16))),
          body: RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _f;
            },
            child: ListView(padding: const EdgeInsets.all(16), children: [
              if (course['description'] != null)
                Text(course['description'], style: const TextStyle(color: Colors.grey)),

              if (lessons.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300, width: 2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('Явц', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text('$done/${lessons.length} хичээл · $progress%',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: kOrange)),
                    ]),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: progress / 100, minHeight: 10,
                        color: kTeal, backgroundColor: Colors.grey.shade200,
                      ),
                    ),
                  ]),
                ),
              ],

              // ----- Хичээлүүд -----
              _title('Хичээлүүд',
                  action: staff
                      ? FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: kTeal),
                          onPressed: () => _addLesson(lessons.length + 1),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Нэмэх'))
                      : null),
              if (lessons.isEmpty) _empty('Хичээл нэмэгдээгүй байна.'),
              ...lessons.asMap().entries.map((e) {
                final l = e.value;
                final ok = l['completed'] == true;
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.grey.shade300, width: 2),
                  ),
                  child: ListTile(
                    onTap: () async {
                      await Navigator.push(context,
                          MaterialPageRoute(builder: (_) => LessonScreen(widget.courseId, l['id'])));
                      _reload();
                    },
                    leading: CircleAvatar(
                      backgroundColor: ok ? Colors.green.shade100 : Colors.grey.shade200,
                      child: ok
                          ? Icon(Icons.check, color: Colors.green.shade700)
                          : Text('${e.key + 1}'),
                    ),
                    title: Text(l['title'],
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: ok ? Colors.green.shade700 : null)),
                    trailing: staff
                        ? IconButton(
                            icon: Icon(Icons.delete_outline, color: Colors.red.shade300),
                            onPressed: () async {
                              if (!await confirmDialog(context, 'Хичээл устгах уу?')) return;
                              _run(() => CourseService.deleteLesson(l['id']));
                            })
                        : const Icon(Icons.chevron_right),
                  ),
                );
              }),

              // ----- Даалгавар -----
              _title('Даалгавар',
                  action: staff
                      ? FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: kOrange),
                          onPressed: _addAssignment,
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Нэмэх'))
                      : null),
              if (assignments.isEmpty) _empty('Даалгавар байхгүй байна.'),
              ...assignments.map((a) {
                final due = a['due_date'] == null ? null : DateTime.parse(a['due_date']).toLocal();
                final submitted = a['submitted'] == true;
                final overdue = !submitted && due != null && due.isBefore(DateTime.now());
                final soon = !submitted && due != null && !overdue &&
                    due.difference(DateTime.now()).inHours < 48;
                final color = overdue ? Colors.red : soon ? kOrange : Colors.grey;
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  color: overdue ? Colors.red.shade50 : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                        color: overdue || soon ? color.withOpacity(0.5) : Colors.grey.shade300,
                        width: 2),
                  ),
                  child: ListTile(
                    onTap: () async {
                      await Navigator.push(context,
                          MaterialPageRoute(builder: (_) => AssignmentScreen(widget.courseId, a['id'])));
                      _reload();
                    },
                    leading: Text(submitted ? '✅' : overdue ? '🚨' : soon ? '⏰' : '📝',
                        style: const TextStyle(fontSize: 24)),
                    title: Text(a['title'],
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: overdue ? Colors.red.shade700 : null)),
                    subtitle: Wrap(spacing: 8, children: [
                      if (due != null)
                        Text(
                          overdue ? 'Хугацаа дууссан'
                              : soon ? 'Удахгүй дуусна'
                              : 'Хугацаа: ${DateFormat('yyyy.MM.dd').format(due)}',
                          style: TextStyle(fontSize: 12, color: color,
                              fontWeight: overdue || soon ? FontWeight.bold : null),
                        ),
                      if (submitted && a['grade'] != null)
                        pill('Дүн: ${a['grade']}', Colors.green),
                      if (submitted && a['grade'] == null) pill('Шалгагдаж байна', kOrange),
                    ]),
                    trailing: staff
                        ? IconButton(
                            icon: Icon(Icons.delete_outline, color: Colors.red.shade300),
                            onPressed: () async {
                              if (!await confirmDialog(context, 'Даалгавар устгах уу?')) return;
                              _run(() => CourseService.deleteAssignment(a['id']));
                            })
                        : const Icon(Icons.chevron_right),
                  ),
                );
              }),

              // ----- Илгээсэн даалгавар (фаси/админ) -----
              if (staff && subs.isNotEmpty) ...[
                _title('Илгээсэн даалгаврууд (${subs.length})'),
                ...subs.map((s) {
                  final title = assignments
                      .where((a) => a['id'] == s['assignment_id'])
                      .map((a) => a['title'])
                      .firstOrNull;
                  final pr = s['profiles'] as Map<String, dynamic>?;
                  return Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.grey.shade300, width: 2),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                          Text(pr?['full_name'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text('@${pr?['custom_id'] ?? ''}',
                              style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          if (title != null) pill('$title', kOrange),
                        ]),
                        if ((s['content'] ?? '').toString().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(s['content'], style: const TextStyle(color: Colors.black54)),
                          ),
                        if (s['file_url'] != null)
                          TextButton.icon(
                            onPressed: () => openUrl(s['file_url']),
                            icon: const Icon(Icons.attach_file, size: 16),
                            label: const Text('Файл харах'),
                          ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: s['grade'] != null
                              ? pill('Дүн: ${s['grade']}', Colors.green)
                              : FilledButton(
                                  style: FilledButton.styleFrom(backgroundColor: kOrange),
                                  onPressed: () => _grade(s['id']),
                                  child: const Text('Дүн өгөх')),
                        ),
                      ]),
                    ),
                  );
                }),
              ],
              const SizedBox(height: 40),
            ]),
          ),
        );
      },
    );
  }
}