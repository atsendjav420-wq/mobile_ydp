import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _sb = Supabase.instance.client;

class CourseService {
  // ---------- Файл ----------
  static Future<String> upload(String bucket, String path, PlatformFile f) async {
    await _sb.storage
        .from(bucket)
        .uploadBinary(path, f.bytes!, fileOptions: const FileOptions(upsert: true));
    return _sb.storage.from(bucket).getPublicUrl(path);
  }

  // ---------- Курсүүд ----------
  static Future<List<Map<String, dynamic>>> coursesWithProgress(String uid) async {
    final courses =
        await _sb.from('courses').select().order('created_at', ascending: false);
    final lessons = await _sb.from('lessons').select('id, course_id');
    final done = await _sb.from('lesson_progress').select('lesson_id').eq('user_id', uid);
    final doneIds = {for (final d in done) d['lesson_id'] as String};

    return courses.map<Map<String, dynamic>>((c) {
      final ls = lessons.where((l) => l['course_id'] == c['id']).toList();
      final n = ls.where((l) => doneIds.contains(l['id'])).length;
      return {
        ...c,
        'lesson_count': ls.length,
        'progress': ls.isEmpty ? 0 : (n * 100 / ls.length).round(),
      };
    }).toList();
  }

  static Future<void> createCourse(String title, String? desc, String? coverUrl) =>
      _sb.from('courses').insert({
        'title': title,
        'description': desc,
        'cover_url': coverUrl,
        'created_by': _sb.auth.currentUser!.id,
      });

  static Future<void> deleteCourse(String id) =>
      _sb.from('courses').delete().eq('id', id);

  // ---------- Курсийн дэлгэрэнгүй ----------
  static Future<Map<String, dynamic>> courseDetail(String courseId, String uid) async {
    final course = await _sb.from('courses').select().eq('id', courseId).single();
    final lessons = await _sb
        .from('lessons')
        .select()
        .eq('course_id', courseId)
        .order('order_num', ascending: true);
    final assignments = await _sb
        .from('assignments')
        .select()
        .eq('course_id', courseId)
        .order('due_date', ascending: true, nullsFirst: false);
    final prog = await _sb.from('lesson_progress').select('lesson_id').eq('user_id', uid);
    final subs =
        await _sb.from('submissions').select('assignment_id, grade').eq('user_id', uid);

    final doneIds = {for (final p in prog) p['lesson_id'] as String};
    final subMap = {for (final s in subs) s['assignment_id'] as String: s};

    return {
      'course': course,
      'lessons': lessons.map((l) => {...l, 'completed': doneIds.contains(l['id'])}).toList(),
      'assignments': assignments
          .map((a) => {
                ...a,
                'submitted': subMap.containsKey(a['id']),
                'grade': subMap[a['id']]?['grade'],
              })
          .toList(),
    };
  }

  /// Фаси/админд: курсийн бүх илгээлт
  static Future<List<Map<String, dynamic>>> courseSubmissions(List<String> aIds) async {
    if (aIds.isEmpty) return [];
    final rows = await _sb
        .from('submissions')
        .select('*, profiles(full_name, custom_id)')
        .inFilter('assignment_id', aIds);
    return List<Map<String, dynamic>>.from(rows);
  }

  // ---------- Хичээл ----------
  static Future<void> addLesson(String courseId, String title, String content,
          String? fileUrl, int order) =>
      _sb.from('lessons').insert({
        'course_id': courseId,
        'title': title,
        'content': content,
        'file_url': fileUrl,
        'order_num': order,
      });

  static Future<void> deleteLesson(String id) =>
      _sb.from('lessons').delete().eq('id', id);

  static Future<Map<String, dynamic>> lessonDetail(String lessonId, String uid) async {
    final lesson = await _sb.from('lessons').select().eq('id', lessonId).single();
    final prog = await _sb
        .from('lesson_progress')
        .select('id')
        .eq('user_id', uid)
        .eq('lesson_id', lessonId)
        .maybeSingle();
    return {'lesson': lesson, 'completed': prog != null};
  }

  static Future<void> setLessonComplete(String lessonId, String uid, bool done) async {
    if (done) {
      await _sb.from('lesson_progress').insert({'user_id': uid, 'lesson_id': lessonId});
    } else {
      await _sb
          .from('lesson_progress')
          .delete()
          .eq('user_id', uid)
          .eq('lesson_id', lessonId);
    }
  }

  // ---------- Даалгавар ----------
  static Future<void> addAssignment(
          String courseId, String title, String? desc, DateTime? due) =>
      _sb.from('assignments').insert({
        'course_id': courseId,
        'title': title,
        'description': desc,
        'due_date': due?.toUtc().toIso8601String(),
      });

  static Future<void> deleteAssignment(String id) =>
      _sb.from('assignments').delete().eq('id', id);

  static Future<Map<String, dynamic>> assignmentDetail(String aId, String uid) async {
    final a = await _sb.from('assignments').select().eq('id', aId).single();
    final sub = await _sb
        .from('submissions')
        .select()
        .eq('assignment_id', aId)
        .eq('user_id', uid)
        .maybeSingle();
    return {'assignment': a, 'submission': sub};
  }

  static Future<void> submitAssignment(
          String aId, String uid, String content, String? fileUrl) =>
      _sb.from('submissions').insert({
        'assignment_id': aId,
        'user_id': uid,
        'content': content,
        'file_url': fileUrl,
      });

  static Future<void> grade(String subId, int grade, String? feedback) => _sb
      .from('submissions')
      .update({'grade': grade, 'feedback': feedback}).eq('id', subId);
}