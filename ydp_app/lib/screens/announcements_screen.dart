import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/data_service.dart';
import '../theme.dart';
import '../widgets.dart';

const _categories = [
  ('all', 'Бүгд'),
  ('general', 'Ерөнхий'),
  ('urgent', 'Яаралтай'),
  ('event', 'Үйл явдал'),
  ('schedule', 'Хуваарь'),
];

const _catLabels = {
  'general': 'Ерөнхий',
  'urgent': 'Яаралтай',
  'event': 'Үйл явдал',
  'schedule': 'Хуваарь',
};

Color _catColor(String c) {
  switch (c) {
    case 'urgent':
      return Colors.red;
    case 'event':
      return Colors.purple;
    case 'schedule':
      return Colors.blue;
    default:
      return kTeal;
  }
}

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});
  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  late Future<List<Map<String, dynamic>>> _f;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _f = DataService.announcements(200);
  }

  void _reload() => setState(() => _f = DataService.announcements(200));

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      SizedBox(
        height: 56,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          children: _categories.map((c) {
            final active = _filter == c.$1;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(c.$2,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: active ? Colors.white : null)),
                selected: active,
                selectedColor: kTeal,
                showCheckmark: false,
                onSelected: (_) => setState(() => _filter = c.$1),
              ),
            );
          }).toList(),
        ),
      ),
      Expanded(
        child: RefreshIndicator(
          onRefresh: () async {
            _reload();
            await _f;
          },
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _f,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return ListView(children: [
                  Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('Алдаа: ${snap.error}'))
                ]);
              }
              final list = snap.data!
                  .where((a) =>
                      _filter == 'all' ||
                      (a['category'] ?? 'general') == _filter)
                  .toList();
              if (list.isEmpty) {
                return ListView(children: const [
                  SizedBox(height: 100),
                  Center(child: Text('📢', style: TextStyle(fontSize: 48))),
                  SizedBox(height: 8),
                  Center(
                      child: Text('Мэдээлэл байхгүй',
                          style: TextStyle(fontWeight: FontWeight.bold))),
                ]);
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: list.length,
                itemBuilder: (_, i) => _card(list[i]),
              );
            },
          ),
        ),
      ),
    ]);
  }

  Widget _card(Map<String, dynamic> a) {
    final cat = (a['category'] ?? 'general') as String;
    final pinned = a['pinned'] == true;
    final date = DateFormat('yyyy.MM.dd')
        .format(DateTime.parse(a['created_at']).toLocal());
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: pinned ? kOrange.withOpacity(0.03) : null,
        border: Border.all(
            color: pinned ? kOrange.withOpacity(0.4) : Colors.grey.shade300,
            width: 2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Wrap(spacing: 6, runSpacing: 4, children: [
              if (pinned) pill('📌 Бэхэлсэн', kOrange),
              if (cat != 'general') pill(_catLabels[cat] ?? cat, _catColor(cat)),
            ]),
          ),
          pill(date, kTeal),
        ]),
        const SizedBox(height: 8),
        Text(a['title'],
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text(a['content'],
            style: const TextStyle(color: Colors.black54, height: 1.5)),
      ]),
    );
  }
}