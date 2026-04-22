// Domain entity — pure Dart, no Flutter/framework dependencies
class UserEntity {
  final String id;
  final String name;
  final String? email;
  final String? phone;
  final String? avatar;
  final String bio;
  final bool isOnline;
  final DateTime? lastSeen;

  const UserEntity({
    required this.id,
    required this.name,
    this.email,
    this.phone,
    this.avatar,
    this.bio = '',
    this.isOnline = false,
    this.lastSeen,
  });
}
