class AppUser {
  final int? id;
  final String name;
  final String email;
  final String role;
  final String passwordHash;
  final String salt;
  final String? createdAt;

  AppUser({
    this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.passwordHash,
    required this.salt,
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'email': email.toLowerCase().trim(),
        'role': role,
        'password_hash': passwordHash,
        'salt': salt,
        'created_at': createdAt ?? DateTime.now().toIso8601String(),
      };

  factory AppUser.fromMap(Map<String, dynamic> m) => AppUser(
        id: m['id'] as int?,
        name: m['name'] as String? ?? '',
        email: m['email'] as String? ?? '',
        role: m['role'] as String? ?? 'billing',
        passwordHash: m['password_hash'] as String? ?? '',
        salt: m['salt'] as String? ?? '',
        createdAt: m['created_at'] as String?,
      );

  AppUser copyWithoutSecrets() => AppUser(
        id: id,
        name: name,
        email: email,
        role: role,
        passwordHash: '',
        salt: '',
        createdAt: createdAt,
      );
}
