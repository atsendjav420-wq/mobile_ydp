import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _sb = Supabase.instance.client;

typedef DbRow = Map<String, dynamic>;
List<DbRow> _rows(dynamic r) => List<DbRow>.from(r);

class Svc {
  static String get uid => _sb.auth.currentUser!.id;
  static String _now() => DateTime.now().toUtc().toIso8601String();

  // ---------- app_settings ----------
  static Future<String?> getSetting(String key) async {
    final r = await _sb.from('app_settings').select('value').eq('key', key).maybeSingle();
    return r?['value'] as String?;
  }

  static Future<void> setSetting(String key, String value) => _sb
      .from('app_settings')
      .upsert({'key': key, 'value': value, 'updated_at': _now()}, onConflict: 'key');

  // ---------- Crush / Wish ----------
  static Future<List<DbRow>> feedback(String type) async => _rows(await _sb
      .from('feedback')
      .select()
      .eq('type', type)
      .order('created_at', ascending: false));

  static Future<void> sendFeedback(String type, String content) =>
      _sb.from('feedback').insert({'user_id': uid, 'type': type, 'content': content});

  // ---------- Материал ----------
  static Future<List<DbRow>> resources(String cat) async {
    var q = _sb.from('resources').select();
    if (cat != 'all') q = q.eq('category', cat);
    return _rows(await q.order('created_at', ascending: false));
  }

  static Future<void> addResource(String title, String url, String cat) =>
      _sb.from('resources').insert(
          {'title': title, 'file_url': url, 'category': cat, 'uploaded_by': uid});

  static Future<void> deleteResource(String id) =>
      _sb.from('resources').delete().eq('id', id);

  // ---------- Ирц ----------
  static Future<Map<String, String>> attendanceFor(String date) async {
    final r = await _sb.from('attendance').select('user_id, status').eq('date', date);
    return {for (final a in r) a['user_id'] as String: a['status'] as String};
  }

  static Future<List<DbRow>> studentsWithStats() async {
    final students = await _sb
        .from('profiles')
        .select('id, full_name, custom_id')
        .eq('role', 'student')
        .order('full_name');
    final all = await _sb.from('attendance').select('user_id, status');
    return students.map<DbRow>((s) {
      final mine = all.where((a) => a['user_id'] == s['id']).toList();
      return {
        ...s,
        'total': mine.length,
        'present': mine.where((a) => a['status'] == 'present').length,
      };
    }).toList();
  }

  static Future<void> markAttendance(String userId, String date, String status) =>
      _sb.from('attendance').upsert(
          {'user_id': userId, 'date': date, 'status': status, 'marked_by': uid},
          onConflict: 'user_id,date');

  // ---------- Хэрэглэгчид ----------
  static Future<List<DbRow>> otherUsers() async => _rows(await _sb
      .from('profiles')
      .select('id, full_name, custom_id, role')
      .neq('id', uid)
      .order('full_name'));

  // ---------- Chat ----------
  /// Шинэ нь эхэнд (reverse ListView-д зориулсан)
  static Future<List<DbRow>> messages(String? groupId) async {
    var q = _sb.from('messages').select('*, profiles(full_name, custom_id, role)');
    q = groupId == null ? q.isFilter('group_id', null) : q.eq('group_id', groupId);
    return _rows(await q.order('created_at', ascending: false).limit(200));
  }

  static Future<void> sendMessage(String content, String? replyTo, String? groupId) =>
      _sb.from('messages').insert(
          {'user_id': uid, 'content': content, 'reply_to': replyTo, 'group_id': groupId});

  static Future<List<DbRow>> groups() async =>
      _rows(await _sb.from('chat_groups').select().order('created_at'));

  static Future<DbRow> createGroup(String name, List<String> members) async {
    final g = await _sb
        .from('chat_groups')
        .insert({'name': name, 'created_by': uid})
        .select()
        .single();
    final ids = {...members, uid};
    await _sb
        .from('chat_group_members')
        .insert(ids.map((id) => {'group_id': g['id'], 'user_id': id}).toList());
    return g;
  }

  static Future<void> markChatRead(String key) => _sb.from('chat_read_receipts').upsert(
      {'user_id': uid, 'group_id': key, 'last_read_at': _now()},
      onConflict: 'user_id,group_id');

  // ---------- Шууд чат ----------
  static Future<List<DbRow>> dms(String other) async {
    final me = uid;
    return _rows(await _sb
        .from('direct_messages')
        .select()
        .or('and(sender_id.eq.$me,receiver_id.eq.$other),and(sender_id.eq.$other,receiver_id.eq.$me)')
        .order('created_at', ascending: false)
        .limit(200));
  }

  static Future<void> sendDm(String other, String content, String? replyTo) =>
      _sb.from('direct_messages').insert(
          {'sender_id': uid, 'receiver_id': other, 'content': content, 'reply_to': replyTo});

  static Future<void> markDmRead(String other) => _sb.from('dm_read_receipts').upsert(
      {'user_id': uid, 'other_user_id': other, 'last_read_at': _now()},
      onConflict: 'user_id,other_user_id');

  // ---------- Realtime ----------
  static RealtimeChannel listen(String table, VoidCallback onChange) {
    final ch = _sb.channel('rt-$table-${DateTime.now().microsecondsSinceEpoch}');
    ch
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          callback: (_) => onChange(),
        )
        .subscribe();
    return ch;
  }

  static void unlisten(RealtimeChannel? ch) {
    if (ch != null) _sb.removeChannel(ch);
  }
}

/// Онлайн хэрэглэгчид (Realtime Presence)
class PresenceService extends ChangeNotifier {
  RealtimeChannel? _ch;
  Set<String> online = {};
  bool isOnline(String id) => online.contains(id);

  void start(String uid) {
    if (_ch != null) return;
    final ch = _sb.channel('online-users', opts: RealtimeChannelConfig(key: uid));
    ch.onPresenceSync((_) {
      online = ch.presenceState().map((s) => s.key).toSet();
      notifyListeners();
    }).subscribe((status, [error]) async {
      if (status == RealtimeSubscribeStatus.subscribed) {
        await ch.track({'user_id': uid, 'online_at': DateTime.now().toIso8601String()});
      }
    });
    _ch = ch;
  }

  void stop() {
    if (_ch != null) _sb.removeChannel(_ch!);
    _ch = null;
    online = {};
  }
}

final presence = PresenceService();