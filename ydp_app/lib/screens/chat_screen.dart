import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../chat_widgets.dart';
import '../services/auth_service.dart';
import '../services/extra_service.dart';
import '../theme.dart';
import '../widgets.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  String? _group;
  List<DbRow> _msgs = [], _groups = [];
  DbRow? _reply;
  final _c = TextEditingController();
  RealtimeChannel? _ch, _chGroups;
  bool _sending = false, _loading = true;

  @override
  void initState() {
    super.initState();
    _loadGroups();
    _loadMsgs();
    _ch = Svc.listen('messages', _loadMsgs);
    _chGroups = Svc.listen('chat_groups', _loadGroups);
  }

  @override
  void dispose() {
    Svc.unlisten(_ch);
    Svc.unlisten(_chGroups);
    _c.dispose();
    super.dispose();
  }

  Future<void> _loadGroups() async {
    try {
      final g = await Svc.groups();
      if (mounted) setState(() => _groups = g);
    } catch (_) {}
  }

  Future<void> _loadMsgs() async {
    try {
      final m = await Svc.messages(_group);
      if (!mounted) return;
      setState(() {
        _msgs = m;
        _loading = false;
      });
      Svc.markChatRead(_group ?? 'general');
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        snack(context, 'Алдаа: $e');
      }
    }
  }

  void _switch(String? g) {
    setState(() {
      _group = g;
      _reply = null;
      _loading = true;
      _msgs = [];
    });
    _loadMsgs();
  }

  Future<void> _send() async {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    setState(() => _sending = true);
    try {
      await Svc.sendMessage(t, _reply?['id'], _group);
      _c.clear();
      setState(() => _reply = null);
      await _loadMsgs();
    } catch (e) {
      if (mounted) snack(context, 'Илгээхэд алдаа гарлаа: $e');
    }
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _createGroup() async {
    final users = await Svc.otherUsers();
    if (!mounted) return;
    final name = TextEditingController();
    final sel = <String>{};
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Групп чат үүсгэх'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Группийн нэр')),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: users
                      .map((u) => CheckboxListTile(
                            dense: true,
                            value: sel.contains(u['id']),
                            title: Text(u['full_name']),
                            subtitle: Text('@${u['custom_id']} · ${roleLabel(u['role'])}'),
                            onChanged: (v) =>
                                set(() => v == true ? sel.add(u['id']) : sel.remove(u['id'])),
                          ))
                      .toList(),
                ),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Цуцлах')),
            FilledButton(
              onPressed: () {
                if (name.text.trim().isNotEmpty && sel.isNotEmpty) Navigator.pop(ctx, true);
              },
              child: const Text('Үүсгэх'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      final g = await Svc.createGroup(name.text.trim(), sel.toList());
      await _loadGroups();
      _switch(g['id']);
    } catch (e) {
      if (mounted) snack(context, 'Алдаа: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AuthService>().profile!;
    final staff = p.isFaci || p.isAdmin;

    return Column(children: [
      SizedBox(
        height: 54,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          children: [
            _tab('Ерөнхий', _group == null, kTeal, () => _switch(null)),
            ..._groups.map((g) => _tab(g['name'], _group == g['id'], kOrange, () => _switch(g['id']))),
            if (staff)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: OutlinedButton(onPressed: _createGroup, child: const Text('+ Групп')),
              ),
          ],
        ),
      ),
      Expanded(
        child: _loading
            ? const Center(child:

cat > lib/screens/direct_chat_screen.dart << 'EOF'
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../chat_widgets.dart';
import '../services/auth_service.dart';
import '../services/extra_service.dart';
import '../widgets.dart';

class DirectChatScreen extends StatefulWidget {
  const DirectChatScreen({super.key});
  @override
  State<DirectChatScreen> createState() => _DirectChatScreenState();
}

class _DirectChatScreenState extends State<DirectChatScreen> {
  late Future<List<DbRow>> _f = Svc.otherUsers();
  String _q = '';

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          onChanged: (v) => setState(() => _q = v.toLowerCase()),
          decoration: InputDecoration(
            hintText: 'Хайх...',
            prefixIcon: const Icon(Icons.search),
            isDense: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      Expanded(
        child: FutureBuilder<List<DbRow>>(
          future: _f,
          builder: (context, snap) {
            if (!snap.hasData) {
              return Center(child: snap.hasError ? Text('Алдаа: ${snap.error}') : const CircularProgressIndicator());
            }
            return ListenableBuilder(
              listenable: presence,
              builder: (_, __) {
                final users = snap.data!
                    .where((u) =>
                        u['full_name'].toString().toLowerCase().contains(_q) ||
                        u['custom_id'].toString().toLowerCase().contains(_q))
                    .toList();
                if (users.isEmpty) return const Center(child: Text('Хэрэглэгч олдсонгүй'));
                return ListView.separated(
                  itemCount: users.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final u = users[i];
                    return ListTile(
                      leading: avatar(u['full_name'], u['role'], online: presence.isOnline(u['id'])),
                      title: Row(children: [
                        Flexible(child: Text(u['full_name'], overflow: TextOverflow.ellipsis)),
                        if (u['role'] != 'student')
                          Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: Text(roleLabel(u['role']),
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: roleColor(u['role']))),
                          ),
                      ]),
                      subtitle: Text('@${u['custom_id']}'),
                      onTap: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => DmScreen(u))),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    ]);
  }
}

class DmScreen extends StatefulWidget {
  final DbRow other;
  const DmScreen(this.other, {super.key});
  @override
  State<DmScreen> createState() => _DmScreenState();
}

class _DmScreenState extends State<DmScreen> {
  List<DbRow> _msgs = [];
  DbRow? _reply;
  final _c = TextEditingController();
  RealtimeChannel? _ch;
  bool _sending = false, _loading = true;

  String get _otherId => widget.other['id'];

  @override
  void initState() {
    super.initState();
    _load();
    _ch = Svc.listen('direct_messages', _load);
  }

  @override
  void dispose() {
    Svc.unlisten(_ch);
    _c.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final m = await Svc.dms(_otherId);
      if (!mounted) return;
      setState(() {
        _msgs = m;
        _loading = false;
      });
      Svc.markDmRead(_otherId);
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        snack(context, 'Алдаа: $e');
      }
    }
  }

  Future<void> _send() async {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    setState(() => _sending = true);
    try {
      await Svc.sendDm(_otherId, t, _reply?['id']);
      _c.clear();
      setState(() => _reply = null);
      await _load();
    } catch (e) {
      if (mounted) snack(context, 'Илгээхэд алдаа гарлаа: $e');
    }
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthService>().profile!;
    final o = widget.other;
    return Scaffold(
      appBar: AppBar(
        title: ListenableBuilder(
          listenable: presence,
          builder: (_, __) => Row(children: [
            avatar(o['full_name'], o['role'], size: 36, online: presence.isOnline(_otherId)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(o['full_name'], style: const TextStyle(fontSize: 15), overflow: TextOverflow.ellipsis),
                Text(presence.isOnline(_otherId) ? 'Идэвхтэй' : 'Идэвхгүй · @${o['custom_id']}',
                    style: TextStyle(
                        fontSize: 11,
                        color: presence.isOnline(_otherId) ? Colors.green : Colors.grey)),
              ]),
            ),
          ]),
        ),
      ),
      body: Column(children: [
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _msgs.isEmpty
                  ? Center(child: Text('${o['full_name']}-тай ярилцлага эхлүүлээрэй!',
                      style: const TextStyle(color: Colors.grey)))
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(12),
                      itemCount: _msgs.length,
                      itemBuilder: (_, i) {
                        final m = _msgs[i];
                        final mine = m['sender_id'] == me.id;
                        final replied = m['reply_to'] == null
                            ? null
                            : _msgs.where((x) => x['id'] == m['reply_to']).firstOrNull;
                        return chatBubble(
                          mine: mine,
                          senderRole: mine ? me.role : o['role'],
                          text: m['content'],
                          time: DateTime.parse(m['created_at']).toLocal(),
                          replyName: replied == null
                              ? null
                              : (replied['sender_id'] == me.id ? 'Та' : o['full_name']),
                          replyText: replied?['content'],
                          onReply: () => setState(() => _reply = m),
                        );
                      },
                    ),
        ),
        if (_reply != null)
          replyBar(_reply!['sender_id'] == me.id ? 'Өөрийн мессеж' : o['full_name'],
              _reply!['content'], () => setState(() => _reply = null)),
        chatInput(_c, _sending, _reply != null ? 'Хариулт бичих...' : 'Мессеж бичих...', _send),
      ]),
    );
  }
}
