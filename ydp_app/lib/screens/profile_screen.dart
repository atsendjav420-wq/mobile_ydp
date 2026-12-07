import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import '../services/course_service.dart';
import '../theme.dart';
import '../widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _sb = Supabase.instance.client;
  late final TextEditingController _name;
  late final TextEditingController _phone;
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  bool _uploading = false, _saving = false, _pwSaving = false;
  String? _avatarBust;

  @override
  void initState() {
    super.initState();
    final p = context.read<AuthService>().profile!;
    _name = TextEditingController(text: p.fullName);
    _phone = TextEditingController(text: p.phone ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _pw.dispose();
    _pw2.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final p = context.read<AuthService>().profile!;
    final r = await FilePicker.platform
        .pickFiles(type: FileType.image, withData: true);
    if (r == null) return;
    final f = r.files.first;
    if (f.size > 2 * 1024 * 1024) {
      snack(context, 'Зураг 2MB-аас бага байх ёстой.');
      return;
    }
    setState(() => _uploading = true);
    try {
      final url =
          await CourseService.upload('avatars', 'avatars/${p.id}.${f.extension}', f);
      await _sb.from('profiles').update({'avatar_url': url}).eq('id', p.id);
      _avatarBust = '?t=${DateTime.now().millisecondsSinceEpoch}';
      if (mounted) {
        await context.read<AuthService>().loadProfile();
        if (mounted) snack(context, 'Зураг амжилттай солигдлоо!');
      }
    } catch (e) {
      if (mounted) snack(context, 'Зураг оруулахад алдаа гарлаа: $e');
    }
    if (mounted) setState(() => _uploading = false);
  }

  Future<void> _save() async {
    final p = context.read<AuthService>().profile!;
    if (_name.text.trim().isEmpty) {
      snack(context, 'Нэрээ оруулна уу.');
      return;
    }
    setState(() => _saving = true);
    try {
      await _sb.from('profiles').update({
        'full_name': _name.text.trim(),
        'phone': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      }).eq('id', p.id);
      if (mounted) {
        await context.read<AuthService>().loadProfile();
        if (mounted) snack(context, 'Мэдээлэл амжилттай хадгалагдлаа!');
      }
    } catch (e) {
      if (mounted) snack(context, 'Хадгалахад алдаа гарлаа.');
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _changePassword() async {
    if (_pw.text.length < 6) {
      snack(context, 'Хамгийн багадаа 6 тэмдэгт.');
      return;
    }
    if (_pw.text != _pw2.text) {
      snack(context, 'Нууц үг таарахгүй байна.');
      return;
    }
    setState(() => _pwSaving = true);
    try {
      await _sb.auth.updateUser(UserAttributes(password: _pw.text));
      _pw.clear();
      _pw2.clear();
      if (mounted) snack(context, 'Нууц үг амжилттай солигдлоо!');
    } on AuthException catch (e) {
      if (mounted) snack(context, e.message);
    } catch (e) {
      if (mounted) snack(context, 'Алдаа: $e');
    }
    if (mounted) setState(() => _pwSaving = false);
  }

  InputDecoration _dec(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final p = auth.profile!;
    final accent = p.isFaci ? kOrange : p.isAdmin ? Colors.red : kTeal;
    final roleLabel = p.isFaci ? 'Фаси' : p.isAdmin ? 'Админ' : 'Сурагч';
    const stageLabels = {'stage1': 'Stage 1', 'stage2': 'Stage 2', 'stage3': 'Stage 3'};
    const stageColors = {
      'stage1': Colors.blue,
      'stage2': Colors.purple,
      'stage3': Colors.green,
    };

    return ListView(padding: const EdgeInsets.all(20), children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          border: Border.all(color: accent.withOpacity(0.25), width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(children: [
          Row(children: [
            GestureDetector(
              onTap: _uploading ? null : _pickAvatar,
              child: Stack(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 80,
                    height: 80,
                    child: p.avatarUrl != null
                        ? Image.network('${p.avatarUrl}${_avatarBust ?? ''}',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _initial(p.fullName, accent))
                        : _initial(p.fullName, accent),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration:
                        const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                    child: _uploading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.camera_alt, size: 14, color: Colors.white),
                  ),
                ),
              ]),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.fullName,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Text('@${p.customId}', style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, children: [
                  pill(roleLabel, accent),
                  if (p.isStudent && p.stage != null)
                    pill(stageLabels[p.stage] ?? p.stage!, stageColors[p.stage] ?? Colors.grey),
                ]),
              ]),
            ),
          ]),
          const SizedBox(height: 20),
          TextField(controller: _name, decoration: _dec('Овог нэр')),
          const SizedBox(height: 14),
          TextField(
              controller: TextEditingController(text: p.email),
              enabled: false,
              decoration: _dec('И-мэйл')),
          const SizedBox(height: 14),
          TextField(
              controller: TextEditingController(text: p.customId),
              enabled: false,
              decoration: _dec('ID')),
          const SizedBox(height: 14),
          TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: _dec('Утасны дугаар', hint: '+976 ...')),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: kTeal,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Хадгалж байна...' : 'Хадгалах'),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 20),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300, width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Нууц үг солих',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          TextField(
              controller: _pw,
              obscureText: true,
              decoration: _dec('Шинэ нууц үг', hint: 'Хамгийн багадаа 6 тэмдэгт')),
          const SizedBox(height: 14),
          TextField(
              controller: _pw2,
              obscureText: true,
              decoration: _dec('Нууц үг давтах')),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: kOrange,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: _pwSaving ? null : _changePassword,
              child: Text(_pwSaving ? 'Солиж байна...' : 'Нууц үг солих'),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 20),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(foregroundColor: Colors.red, minimumSize: const Size.fromHeight(48)),
        onPressed: auth.signOut,
        icon: const Icon(Icons.logout),
        label: const Text('Гарах'),
      ),
      const SizedBox(height: 30),
    ]);
  }

  Widget _initial(String name, Color c) => Container(
        color: c,
        alignment: Alignment.center,
        child: Text(name.characters.first.toUpperCase(),
            style: const TextStyle(
                fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
      );
}