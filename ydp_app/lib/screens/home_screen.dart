import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/data_service.dart';
import '../theme.dart';
import 'assignment_screen.dart';
import 'main_shell.dart' show ComingSoon;
import 'topics_screen.dart';
import 'announcements_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<_HomeData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_HomeData> _load() async {
    final p = context.read<AuthService>().profile!;
    final staff = p.isFaci || p.isAdmin;
    final r = await Future.wait([
      staff ? DataService.faciStats() : DataService.studentStats(),
      DataService.announcements(3),
      DataService.upcomingDeadlines(p.id),
    ]);
    return _HomeData(
      r[0] as Map<String, int>,
      r[1] as List<Map<String, dynamic>>,
      r[2] as List<Deadline>,
    );
  }

  void _open(String title) {
  final Widget page = switch (title) {
    'Топаки' => Scaffold(
        appBar: AppBar(title: const Text('Топаки')),
        body: const TopicsScreen()),
    'Мэдээлэл' => Scaffold(
        appBar: AppBar(title: const Text('Мэдээлэл')),
        body: const AnnouncementsScreen()),
    _ => ComingSoon(title),
  };
  Navigator.push(context, MaterialPageRoute(builder: (_) => page));
}

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AuthService>().profile!;
    final staff = p.isFaci || p.isAdmin;
    final accent = p.isFaci ? kOrange : kTeal;

    final stats = staff
        ? [
            ('Сурагч', '🎓', 'students'),
            ('Feedback', '💬', 'feedback'),
            ('Топаки', '📚', 'courses'),
            ('Мэдээлэл', '📢', 'announcements'),
          ]
        : [
            ('Мэдээлэл', '📢', 'announcements'),
            ('Топаки', '📚', 'topics'),
          ];

    final links = staff
        ? [
            ('Feedback', '💬'),
            ('Топаки', '📚'),
            ('Мэдээлэл', '📢'),
            ('Chat', '💬'),
            ('Crush Box', '💌'),
            ('Wish Box', '✨'),
          ]
        : [
            ('Мэдээлэл', '📢'),
            ('Топаки', '📚'),
            ('Crush Box', '💌'),
            ('Wish Box', '✨'),
            ('Chat', '💬'),
          ];

    return RefreshIndicator(
      onRefresh: () async {
        setState(() => _future = _load());
        await _future;
      },
      child: FutureBuilder<_HomeData>(
        future: _future,
        builder: (context, snap) {
          final d = snap.data;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('Сайн байна уу, ${p.fullName}!',
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                  staff
                      ? 'Фаси удирдлагын самбар'
                      : 'YDP хөтөлбөрт тавтай морил',
                  style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 20),

              // Статистик
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.2,
                children: stats.map((s) {
                  final v = d?.stats[s.$3];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.06),
                      border: Border.all(
                          color: accent.withOpacity(0.2), width: 2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(s.$2, style: const TextStyle(fontSize: 18)),
                            Text(v?.toString() ?? '–',
                                style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: accent)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(s.$1,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.grey)),
                      ],
                    ),
                  );
                }).toList(),
              ),

              // Шуурхай холбоос
              const SizedBox(height: 24),
              const Text('Шуурхай холбоос',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: links
                    .map((l) => InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _open(l.$1),
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: staff
                                      ? kOrange.withOpacity(0.25)
                                      : Colors.grey.shade300,
                                  width: 2),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(l.$2,
                                    style: const TextStyle(fontSize: 26)),
                                const SizedBox(height: 6),
                                Text(l.$1,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ))
                    .toList(),
              ),

              // Дуусах хугацаа
              if (d != null && d.deadlines.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Text('Дуусах хугацаа ойртож буй даалгавар',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                ...d.deadlines.map(_deadlineTile),
              ],

              // Зарлал
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Сүүлийн мэдээлэл',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  TextButton(
                    onPressed: () => _open('Мэдээлэл'),
                    child:
                        Text('Бүгдийг харах', style: TextStyle(color: accent)),
                  ),
                ],
              ),
              if (snap.connectionState == ConnectionState.waiting && d == null)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (snap.hasError)
                Text('Өгөгдөл ачаалахад алдаа гарлаа: ${snap.error}')
              else if (d != null && d.announcements.isEmpty)
                Container(
                  padding: const EdgeInsets.all(28),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300, width: 2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text('Одоогоор мэдээлэл байхгүй байна.',
                      style: TextStyle(color: Colors.grey)),
                )
              else
                ...?d?.announcements.map((a) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(16),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(
                            color: staff
                                ? kOrange.withOpacity(0.25)
                                : Colors.grey.shade300,
                            width: 2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a['title'],
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(a['content'],
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.grey)),
                          const SizedBox(height: 8),
                          Text(
                              DateFormat('yyyy.MM.dd').format(
                                  DateTime.parse(a['created_at']).toLocal()),
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                    )),
            ],
          );
        },
      ),
    );
  }

  Widget _deadlineTile(Deadline d) {
    final color = d.isOverdue
        ? Colors.red
        : d.isDueSoon
            ? kOrange
            : Colors.grey;
    final highlight = d.isOverdue || d.isDueSoon;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: highlight ? color.withOpacity(0.06) : null,
        border: Border.all(
            color: highlight ? color.withOpacity(0.4) : Colors.grey.shade300,
            width: 2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => AssignmentScreen(d.courseId, d.id)),
        ),
        leading: Text(d.isOverdue ? '🚨' : d.isDueSoon ? '⏰' : '📝',
            style: const TextStyle(fontSize: 22)),
        title: Text(d.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: d.isOverdue ? Colors.red.shade700 : null)),
        subtitle:
            Text(d.courseTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Text(
          d.isOverdue
              ? 'Хугацаа дууссан'
              : d.isDueSoon
                  ? 'Удахгүй'
                  : DateFormat('MM.dd').format(d.dueDate),
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.bold, color: color),
        ),
      ),
    );
  }
}

class _HomeData {
  final Map<String, int> stats;
  final List<Map<String, dynamic>> announcements;
  final List<Deadline> deadlines;
  _HomeData(this.stats, this.announcements, this.deadlines);
}