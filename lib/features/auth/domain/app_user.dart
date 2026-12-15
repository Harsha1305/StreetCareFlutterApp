/// Role shown as a badge on log cards and in Profile.
enum UserRole {
  chapterLeader('Chapter Leader'),
  hubLeader('Hub Leader'),
  chapterMember('Chapter Member'),
  accountHolder('Account Holder');

  const UserRole(this.label);
  final String label;

  /// Leaders' submissions are auto-approved (events today; logs «proposed»).
  bool get canAutoApprove => this == chapterLeader || this == hubLeader;
}

/// Turns the free-text `users.Type` field into [UserRole] in one place.
class RoleResolver {
  const RoleResolver._();

  static UserRole fromTypeField(String? type) {
    switch (type?.trim()) {
      case 'Chapter Leader':
        return UserRole.chapterLeader;
      case 'Street Care Hub Leader':
      case 'Hub Leader':
        return UserRole.hubLeader;
      case 'Chapter Member':
        return UserRole.chapterMember; // unconfirmed: no field marks a member today
    }
    return UserRole.accountHolder;
  }
}

class AppUser {
  const AppUser({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoUrl,
    this.phone,
    this.role = UserRole.accountHolder,
  });

  final String uid;
  final String displayName;
  final String email;
  final String? photoUrl;
  final String? phone;
  final UserRole role;

  String get firstName => displayName.trim().split(RegExp(r'\s+')).first;
  String get lastName {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    return parts.length > 1 ? parts.sublist(1).join(' ') : '';
  }

  AppUser copyWith({String? displayName, String? photoUrl, UserRole? role}) => AppUser(
        uid: uid,
        displayName: displayName ?? this.displayName,
        email: email,
        photoUrl: photoUrl ?? this.photoUrl,
        phone: phone,
        role: role ?? this.role,
      );
}

/// Name and role shown next to a public log. Never contains email or phone.
class PublicProfile {
  const PublicProfile({required this.name, required this.role, this.photoUrl});
  final String name;
  final UserRole role;
  final String? photoUrl;
}
