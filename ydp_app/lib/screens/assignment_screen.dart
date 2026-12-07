import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/course_service.dart';
import '../theme.dart';
import '../widgets.dart';

class AssignmentScreen extends StatefulWidget {
  final String courseId, assignmentId;
  const AssignmentScreen(this.courseId, this.assignmentId, {super.key});
  @override
  State<AssignmentScreen> createState() => _AssignmentScreenState();
}

class _AssignmentScreenState extends State<AssignmentScreen> {
  late Future<Map<String, dynamic>> _f;
  final _content = TextEditingController();
  PlatformFile? _file;
  bool _busy = false;

  String get _uid => context.read<AuthService>().profile!.id;

  @override
  void initState() {
    super.initState();
    _f = CourseService.assignmentDetail(widget.assignmentId, _uid);
  }

  Future<void> _submit() async {
    if (_content.text.trim().isEmpty && _file == null) {
      snack(context, 'Хариулт эсвэл файл оруулна уу.');
      return;
    }
    setState(() => _busy = true);
    try {
      String? url;
      if (_file != null) {
        url = await CourseService.upload('submissions',
            'submissions/$_uid/${widget.assignmentId}.${_file!.extension}', _file!);
      }
      await CourseService.submitAssignment(
          widget.assignmentId, _uid, _content.text.trim(), url);
      if (mounted) snack(context, 'Даалгавар амжилттай илгээгдлээ!');
      setState(() {
        _f = CourseService.assignmentDetail(widget.assignmentId, _uid);
      });
    } catch (e) {
      if (mounted) snack(context, 'Илгээхэд алдаа гарлаа: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  BoxDecoration _box([Color? bg, Color? border]) => BoxDecoration(
        color: bg,
        border: Border.all(color: border ?? Colors.grey.shade300, width: 2),
        borderRadius: BorderRadius.circular(16),
      );

  @override
  Widget build(BuildContext context) {
    final staff = context.watch<AuthService>().profile!.isFaci ||
        context.watch<AuthService>().profile!.isAdmin;

    return FutureBuilder<Map<String, dynamic>>(
      future: _f,
      builder: (context, snap) {
        if (!snap.hasData) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
                child: snap.hasError
                    ? Text('Даалгавар олдсонгүй.\n${snap.error}')
                    : const CircularProgressIndicator()),
          );
        }
        final a = snap.data!['assignment'] as Map<String, dynamic>;
        final sub = snap.data!['submission'] as Map<String, dynamic>?;
        final due = a['due_date'] == null ? null : DateTime.parse(a['due_date']).toLocal();
        final pastDue = due != null && due.isBefore(DateTime.now());

        return Scaffold(
          appBar: AppBar(title: const Text('Даалгавар', style: TextStyle(fontSize: 16))),
          body: ListView(padding: const EdgeInsets.all(20), children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: _box(),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a['title'], style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                if (due != null) ...[
                  const SizedBox(height: 8),
                  pill(
                    pastDue ? 'Хугацаа дууссан' : 'Хугацаа: ${DateFormat('yyyy.MM.dd').format(due)}',
                    pastDue ? Colors.red : kOrange,
                  ),
                ],
                if (a['description'] != null) ...[
                  const SizedBox(height: 12),
                  Text(a['description'], style: const TextStyle(color: Colors.black54, height: 1.5)),
                ],
              ]),
            ),
            const SizedBox(height: 16),

            if (sub != null)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: _box(Colors.green.shade50, Colors.green.shade200),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Илгээсэн даалгавар',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.green.shade800)),
                  if ((sub['content'] ?? '').toString().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(sub['content'], style: TextStyle(color: Colors.green.shade800)),
                    ),
                  if (sub['file_url'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: Colors.green.shade600),
                        onPressed: () => openUrl(sub['file_url']),
                        icon: const Icon(Icons.attach_file, size: 18),
                        label: const Text('Файл харах'),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    if (sub['created_at'] != null)
                      Text(DateFormat('yyyy.MM.dd').format(DateTime.parse(sub['created_at']).toLocal()),
                          style: TextStyle(fontSize: 12, color: Colors.green.shade600)),
                    sub['grade'] != null
                        ? pill('Дүн: ${sub['grade']}', Colors.green)
                        : pill('Шалгагдаж байна...', kOrange),
                  ]),
                  if (sub['feedback'] != null)
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.all(12),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: Colors.green.shade300),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Багшийн тайлбар:',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green.shade700)),
                        const SizedBox(height: 4),
                        Text(sub['feedback'], style: TextStyle(color: Colors.green.shade800)),
                      ]),
                    ),
                ]),
              )
            else if (!staff)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: _box(),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Даалгавар илгээх',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _content,
                    maxLines: 5,
                    decoration: InputDecoration(
                      hintText: 'Хариултаа бичнэ үү...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.attach_file),
                    label: Text(_file?.name ?? 'Файл хавсаргах (заавал биш)'),
                    onPressed: () async {
                      final r = await FilePicker.platform.pickFiles(withData: true);
                      if (r != null) setState(() => _file = r.files.first);
                    },
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: kOrange,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _busy ? null : _submit,
                      child: Text(_busy ? 'Илгээж байна...' : 'Илгээх'),
                    ),
                  ),
                ]),
              ),
          ]),
        );
      },
    );
  }
}