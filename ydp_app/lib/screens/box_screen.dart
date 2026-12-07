import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/extra_service.dart';
import '../theme.dart';
import '../widgets.dart';

class BoxScreen extends StatefulWidget {
  final String type; // 'crush' | 'wish'
  const BoxScreen(this.type, {super.key});
  @override
  State<BoxScreen> createState() => _BoxScreenState();
}

class _BoxScreenState extends State<BoxScreen> {
  late Future<List<DbRow>> _f = Svc.feedback(widget.type);
  final _c = TextEditingController();
  bool _sending = false;

  bool get _crush => widget.type == 'crush';
  Color get _color => _crush ? kOrange : kTeal;

  Future<void> _send() async {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    setState(() => _sending = true);
    try {
      await Svc.sendFeedback(widget.type, t);
      _c.clear();
      setState(() => _f = Svc.feedback(widget.type));
      if (mounted) snack(context, 'Амжилттай илгээгдлээ!');
    } catch (e) {
      if (mounted) snack(context, 'Алдаа: $e');
    }
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        setState(() => _f = Svc.feedback(widget.type));
        await _f;
      },
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Text(_crush ? 'Нууцаар сэтгэлийн үгээ хуваалцаарай' : 'Хүсэл мөрөөдлөө бичээрэй',
            style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _color.withOpacity(0.05),
            border: Border.all(color: _color.withOpacity(0.3), width: 2),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(children: [
            TextField(
              controller: _c,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: _crush ? 'Зүрхний үгээ бичээрэй...' : 'Хүслээ бичээрэй...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _color),
                onPressed: _sending ? null : _send,
                child: Text(_sending ? 'Илгээж байна...' : 'Илгээх'),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<DbRow>>(
          future: _f,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
            }
            if (snap.hasError) return Text('Алдаа: ${snap.error}');
            final list = snap.data!;
            if (list.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(32),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300, width: 2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(children: [
                  Text(_crush ? '💌' : '✨', style: const TextStyle(fontSize: 40)),
                  const SizedBox(height: 8),
                  const Text('Одоогоор хоосон байна', style: TextStyle(fontWeight: FontWeight.bold)),
                ]),
              );
            }
            return Column(
              children: list
                  .map((m) => Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300, width: 2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(m['content']),
                          const SizedBox(height: 6),
                          Text(DateFormat('yyyy.MM.dd').format(DateTime.parse(m['created_at']).toLocal()),
                              style: const TextStyle(fontSize: 11, color: Colors.grey)),
                        ]),
                      ))
                  .toList(),
            );
          },
        ),
      ]),
    );
  }
}
