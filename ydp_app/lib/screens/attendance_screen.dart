import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/extra_service.dart';
import '../theme.dart';
import '../widgets.dart';

const _statuses = [
  ('present', 'Ирсэн', Colors.green),
  ('absent', 'Ирээгүй', Colors.red),
  ('late', 'Хоцорсон', kOrange),
];

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  DateTime _date = DateTime.now();
  List<DbRow> _students = [];
  Map<String, String> _att = {};
  bool _loading = true;

  String get _d => DateFormat('yyyy-MM-dd').format(_date);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait([Svc.studentsWithStats(), Svc.attendanceFor(_d)]);
      if (!mounted) return;
      setState(() {
        _students = r[0] as List<DbRow>;
        _att = r[1] as Map<String, String>;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        snack(context, 'Алдаа: $e');
      }
    }
  }

  Future<void> _mark(String id, String st) async {
    final old = _att[id];
    setState(() => _att[id] = st); // шууд харуулна
    try {
      await Svc.markAttendance(id, _d, st);
      _load();
    } catch (e) {
      if (mounted) {
        setState(() => old == null ? _att.remove(id) : _att[id] = old);
        snack(context, 'Алдаа: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AuthService>().profile!;
    if (!(p.isFaci || p.isAdmin)) {
      return const Center(child: Text('Энэ хуудас зөвхөн фаси-д зориулагдсан.'));
    }
    int count(String s) => _att.values.where((v) => v == s).length;
    final isToday = DateFormat('yyyy-MM-dd').format(DateTime.now()) == _d;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.event),
            label: Text(DateFormat('yyyy.MM.dd').format(_date)),
            onPressed: () async {
              final r = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2023),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (r != null) {
                setState(() { _date = r; _loading = true; });
                _load();
              }
            },
          ),
          const SizedBox(width: 10),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: isToday ? kOrange : Colors.grey.shade300,
                foregroundColor: isToday ? Colors.white : Colors.black87),
            onPressed: () {
              setState(() { _date = DateTime.now(); _loading = true; });
              _load();
            },
            child: const Text('Өнөөдөр'),
          ),
        ]),
      ),
      if (_att.isNotEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: _statuses.map((s) => Expanded(
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300, width: 2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(children: [
                Text('${count(s.$1)}',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: s.$3)),
                Text(s.$2, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ]),
            ),
          )).toList()),
        ),
      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _students.isEmpty
                ? const Center(child: Text('Сурагч байхгүй.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _students.length,
                    itemBuilder: (_, i) {
                      final s = _students[i];
                      final st = _att[s['id']];
                      final total = s['total'] as int;
                      final present = s['present'] as int;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300, width: 2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            CircleAvatar(
                              backgroundColor: kTeal,
                              child: Text(s['full_name'].toString().characters.first.toUpperCase(),
                                  style: const TextStyle(color: Colors.white)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(s['full_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(
                                  '@${s['custom_id']}'
                                  '${total > 0 ? ' · Ирц: $present/$total (${(present * 100 / total).round()}%)' : ''}',
                                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                                ),
                              ]),
                            ),
                          ]),
                          const SizedBox(height: 10),
                          Row(children: _statuses.map((x) {
                            final on = st == x.$1;
                            return Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: on ? x.$3 : null,
                                    foregroundColor: on ? Colors.white : Colors.grey.shade700,
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(0, 36),
                                  ),
                                  onPressed: () => _mark(s['id'], x.$1),
                                  child: Text(x.$2, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                ),
                              ),
                            );
                          }).toList()),
                        ]),
                      );
                    },
                  ),
      ),
    ]);
  }
}