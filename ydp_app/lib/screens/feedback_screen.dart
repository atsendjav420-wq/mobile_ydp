import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/extra_service.dart';
import '../theme.dart';
import '../widgets.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});
  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _c = TextEditingController();
  String? _link;
  bool _loading = true, _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      _link = await Svc.getSetting('feedback_link');
      _c.text = _link ?? '';
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (_c.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      await Svc.setSetting('feedback_link', _c.text.trim());
      _link = _c.text.trim();
      if (mounted) snack(context, 'Feedback линк хадгалагдлаа!');
    } catch (_) {
      if (mounted) snack(context, 'Алдаа гарлаа');
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AuthService>().profile!;
    final staff = p.isFaci || p.isAdmin;
    if (_loading) return const Center(child: CircularProgressIndicator());

    if (staff) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Сурагчдын feedback өгөх линкийг тохируулна уу (Google Form гэх мэт)',
            style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 14),
        TextField(
          controller: _c,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: 'Feedback линк',
            hintText: 'https://docs.google.com/forms/...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kOrange),
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Хадгалж байна...' : 'Хадгалах'),
          ),
          const SizedBox(width: 12),
          if (_link != null)
            TextButton(onPressed: () => openUrl(_link!), child: const Text('Линк нээх →')),
        ]),
      ]);
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _link != null
            ? Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('💬', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 10),
                const Text('Feedback өгөх', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kOrange),
                  onPressed: () => openUrl(_link!),
                  child: const Text('Feedback өгөх'),
                ),
              ])
            : const Column(mainAxisSize: MainAxisSize.min, children: [
                Text('📭', style: TextStyle(fontSize: 48)),
                SizedBox(height: 10),
                Text('Feedback линк тохируулаагүй байна', style: TextStyle(fontWeight: FontWeight.bold)),
                Text('Фаси эсвэл админ тохируулах хэрэгтэй', style: TextStyle(color: Colors.grey)),
              ]),
      ),
    );
  }
}
