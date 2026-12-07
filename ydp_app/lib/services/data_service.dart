import 'package:supabase_flutter/supabase_flutter.dart';

final _db = Supabase.instance.client;

class Deadline {
  final String id, courseId, title, courseTitle;
  final DateTime dueDate;
  Deadline(this.id, this.courseId, this.title, this.courseTitle, this.dueDate);

  bool get isOverdue => dueDate.isBefore(DateTime.now());
  bool get isDueSoon =>
      !isOverdue && dueDate.difference(DateTime.now()).inDays < 3;
}

class AppNotification {
  final String id, title;
  final String? body, link;
  final bool read;
  final DateTime createdAt;
  AppNotification.fromMap(Map<String, dynamic> m)
      : id = m['id'],
        title = m['title'],
        body = m['body'],
        link = m['link'],
        read = m['read'] ?? false,
        createdAt = DateTime.parse(m['created_at']).toLocal();
}

class DataService {
  static Future<int> _count(String table, {String? col, Object? val}) async {
    var q = _db.from(table).select('id');
    if (col != null) q = q.eq(col, val!);
    final res = await q.count(CountOption.exact);
    return res.count;
  }

  static Future<Map<String, int>> faciStats() async => {
        'students': await _count('profiles', col: 'role', val: 'student'),
        'feedback': await _count('feedback'),
        'courses': await _count('courses'),
        'announcements': await _count('announcements'),
      };

  static Future<Map<String, int>> studentStats() async => {
        'announcements': await _count('announcements'),
        'topics': await _count('courses'),
      };

  static Future<List<Map<String, dynamic>>> announcements(int limit) async {
    final rows = await _db
        .from('announcements')
        .select()
        .order('pinned', ascending: false, nullsFirst: false)
        .order('created_at', ascending: false)
        .limit(limit);
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<List<Deadline>> upcomingDeadlines(String userId) async {
    final rows = await _db
        .from('assignments')
        .select('id, title, due_date, course_id, courses(title)')
        .not('due_date', 'is', null)
        .order('due_date', ascending: true);

    final subs = await _db
        .from('submissions')
        .select('assignment_id')
        .eq('user_id', userId);
    final done = {for (final s in subs) s['assignment_id'] as String};

    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    return rows
        .where((r) => !done.contains(r['id']))
        .map((r) => Deadline(
              r['id'],
              r['course_id'],
              r['title'],
              (r['courses']?['title'] ?? '') as String,
              DateTime.parse(r['due_date']).toLocal(),
            ))
        .where((d) => d.dueDate.isAfter(weekAgo))
        .take(5)
        .toList();
  }

  static Future<int> unreadCount(String userId) async {
    final res = await _db
        .from('notifications')
        .select('id')
        .eq('user_id', userId)
        .eq('read', false)
        .count(CountOption.exact);
    return res.count;
  }

  static Future<List<AppNotification>> notifications(String userId) async {
    final rows = await _db
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(10);
    return rows.map<AppNotification>(AppNotification.fromMap).toList();
  }

  static Future<void> markRead(String id) =>
      _db.from('notifications').update({'read': true}).eq('id', id);

  static Future<void> markAllRead(String userId) => _db
      .from('notifications')
      .update({'read': true})
      .eq('user_id', userId)
      .eq('read', false);
}