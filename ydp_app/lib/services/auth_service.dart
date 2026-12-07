import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile.dart';

class AuthService extends ChangeNotifier {
  final _db = Supabase.instance.client;
  Profile? profile;
  bool loading = true;
  bool _signingIn = false;

  AuthService() {
    _db.auth.onAuthStateChange.listen((_) {
      if (!_signingIn) loadProfile();
    });
    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      final user = _db.auth.currentUser;
      if (user == null) {
        profile = null;
      } else {
        final data =
            await _db.from('profiles').select().eq('id', user.id).maybeSingle();
        profile = data == null ? null : Profile.fromMap(data);
      }
    } catch (_) {
      profile = null;
    }
    loading = false;
    notifyListeners();
  }

  /// Амжилттай бол null, алдаа гарвал алдааны мессеж буцаана.
  Future<String?> signIn({
    required String identifier,
    required String password,
    required String role, // 'student' | 'faci'
  }) async {
    _signingIn = true;
    try {
      var email = identifier.trim();

      if (!email.contains('@')) {
        final row = await _db
            .from('profiles')
            .select('email')
            .eq('custom_id', email)
            .maybeSingle();
        if (row == null) {
          return 'ID олдсонгүй. И-мэйл эсвэл зөв ID оруулна уу.';
        }
        email = row['email'];
      }

      try {
        await _db.auth.signInWithPassword(email: email, password: password);
      } on AuthException {
        return 'И-мэйл эсвэл нууц үг буруу байна.';
      }

      final data = await _db
          .from('profiles')
          .select()
          .eq('id', _db.auth.currentUser!.id)
          .single();
      final p = Profile.fromMap(data);

      if (p.role != role) {
        await _db.auth.signOut();
        final label = role == 'student' ? 'Сурагч' : 'Фаси';
        return 'Энэ бүртгэл "$label" эрхгүй байна.';
      }

      profile = p;
      loading = false;
      notifyListeners();
      return null;
    } catch (_) {
      return 'Алдаа гарлаа. Дахин оролдоно уу.';
    } finally {
      _signingIn = false;
    }
  }

  Future<void> signOut() async {
    await _db.auth.signOut();
    profile = null;
    notifyListeners();
  }
}