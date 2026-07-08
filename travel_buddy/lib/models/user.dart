class AppUser {
  final int id;
  final String name;
  final String email;
  final String? phone;
  final int avatarId;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.avatarId = 0,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'],
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'],
      avatarId: json['avatar_id'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'avatar_id': avatarId,
    };
  }
}