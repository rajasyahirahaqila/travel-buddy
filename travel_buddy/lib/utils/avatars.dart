class Avatars {
  // avatar_id 1-8 map to these images. 0 = no avatar chosen yet.
  static const List<String> paths = [
    'assets/avatars/avatar_1.png',
    'assets/avatars/avatar_2.png',
    'assets/avatars/avatar_3.png',
    'assets/avatars/avatar_4.png',
    'assets/avatars/avatar_5.png',
    'assets/avatars/avatar_6.png',
    'assets/avatars/avatar_7.png',
    'assets/avatars/avatar_8.png',
  ];

  // Returns the image path for a given avatarId (1-8), or null if none chosen.
  static String? pathFor(int avatarId) {
    if (avatarId < 1 || avatarId > paths.length) return null;
    return paths[avatarId - 1];
  }
}