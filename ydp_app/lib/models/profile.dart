class Profile {
  final String id;
  final String fullName;
  final String email;
  final String? phone;
  final String customId;
  final String role; // student | facilitator | admin
  final String? avatarUrl;
  final String? stage;

  Profile({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone,
    required this.customId,
    required this.role,
    this.avatarUrl,
    this.stage,
  });

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: m['id'],
        fullName: m['full_name'],
        email: m['email'],
        phone: m['phone'],
        customId: m['custom_id'],
        role: m['role'],
        avatarUrl: m['avatar_url'],
        stage: m['stage'],
      );

bool get isAdmin => role == 'admin';
bool get isFaci => role == 'faci';
bool get isStudent => role == 'student';
}