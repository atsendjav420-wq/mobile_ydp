import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _id = TextEditingController();
  final _pass = TextEditingController();
  String _role = 'student';
  bool _busy = false;
  String? _error;
  String? _idError;
  String? _passError;

  bool _validate() {
    final id = _id.text.trim();
    _idError = null;
    _passError = null;
    if (id.isEmpty) {
      _idError = 'И-мэйл эсвэл ID оруулна уу.';
    } else if (id.contains('@') &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(id)) {
      _idError = 'И-мэйл хаяг буруу байна.';
    }
    if (_pass.text.isEmpty) _passError = 'Нууц үг оруулна уу.';
    return _idError == null && _passError == null;
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_validate()) {
      setState(() {});
      return;
    }
    setState(() => _busy = true);
    final err = await context.read<AuthService>().signIn(
          identifier: _id.text,
          password: _pass.text,
          role: _role,
        );
    if (mounted) {
      setState(() {
        _busy = false;
        _error = err;
      });
    }
  }

  Widget _roleCard(String id, String label, String sub, String icon, Color color) {
    final active = _role == id;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _role = id),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: active ? color.withOpacity(0.06) : null,
            border: Border.all(color: active ? color : Colors.grey.shade300, width: 2),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(children: [
            Text(icon, style: const TextStyle(fontSize: 26)),
            const SizedBox(height: 6),
            Text(label,
                style: TextStyle(fontWeight: FontWeight.bold, color: active ? color : null)),
            Text(sub, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roleLabel = _role == 'student' ? 'Сурагч' : 'Фаси';
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('YDP',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: kTeal)),
                const Text('Youth Development Program',
                    style: TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 28),
                const Text('Нэвтрэх',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Эрхээ сонгон нэвтэрнэ үү', style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 20),
                Row(children: [
                  _roleCard('student', 'Сурагч', 'Student', '🎓', kTeal),
                  const SizedBox(width: 12),
                  _roleCard('faci', 'Фаси', 'Facilitator', '👨‍🏫', kOrange),
                ]),
                if (_error != null)
                  Container(
                    margin: const EdgeInsets.only(top: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      border: Border.all(color: Colors.red.shade200, width: 2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(_error!, style: TextStyle(color: Colors.red.shade700)),
                  ),
                const SizedBox(height: 20),
                TextField(
                  controller: _id,
                  autocorrect: false,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'И-мэйл эсвэл ID',
                    errorText: _idError,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _pass,
                  obscureText: true,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Нууц үг',
                    errorText: _passError,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: kTeal,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _busy ? null : _submit,
                    child: Text(_busy ? 'Нэвтэрч байна...' : 'Нэвтрэх — $roleLabel'),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}