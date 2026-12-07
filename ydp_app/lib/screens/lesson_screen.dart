import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/course_service.dart';
import '../theme.dart';
import '../widgets.dart';

class LessonScreen extends StatefulWidget {
  final String courseId, lessonId;
  const LessonScreen(this.courseId, this.lessonId, {super.key});
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late Future<Map<String, dynamic>> _f;
  bool _marking = false;

  String get _uid => context.read<AuthService>().profile!.id;

  @override
  void initState() {
    super.initState();
    _f = CourseService.lessonDetail(widget.lessonId, _uid);
  }

  Future<void> _toggle(bool completed) async {
    setState(() => _marking = true);
    try {
      await CourseService.setLessonComplete(widget.lessonId, _uid, !completed);
      _f = CourseService.lessonDetail(widget.lessonId, _uid);
      await _f;
    } catch (e) {
      if (mounted) snack(context, 'Алдаа: $e');
    }
    if (mounted) setState(() => _marking = false);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _f,
      builder: (context, snap) {
        if (!snap.hasData) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
                child: snap.hasError
                    ? Text('Хичээл олдсонгүй.\n${snap.error}')
                    : const CircularProgressIndicator()),
          );
        }
        final lesson = snap.data!['lesson'] as Map<String, dynamic>;
        final completed = snap.data!['completed'] as bool;

        return Scaffold(
          appBar: AppBar(title: const Text('Хичээл', style: TextStyle(fontSize: 16))),
          body: ListView(padding: const EdgeInsets.all(20), children: [
            Text(lesson['title'], style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            MarkdownBody(
              data: lesson['content'] ?? '',
              selectable: true,
              onTapLink: (_, href, __) {
                if (href != null) openUrl(href);
              },
            ),
            if (lesson['file_url'] != null) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  border: Border.all(color: Colors.grey.shade300, width: 2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(children: [
                  const Text('📎', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 12),
                  const Expanded(
                      child: Text('Хавсралт файл', style: TextStyle(fontWeight: FontWeight.bold))),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: kTeal),
                    onPressed: () => openUrl(lesson['file_url']),
                    child: const Text('Татах'),
                  ),
                ]),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: completed ? Colors.green : kTeal,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _marking ? null : () => _toggle(completed),
                child: Text(_marking
                    ? '...'
                    : completed ? '✓ Дууссан — Буцаах' : 'Дууссан гэж тэмдэглэх'),
              ),
            ),
          ]),
        );
      },
    );
  }
}