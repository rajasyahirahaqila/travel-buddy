import 'package:flutter/material.dart';

//cover for trips
class TripCovers {
  // The available cover options, in the order they appear in the picker.
  static const List<String> options = ['sunset', 'city', 'beach', 'mountain'];

  // Maps a cover id to its bundled image asset.
  static String imageFor(String cover) {
    switch (cover) {
      case 'city':
        return 'assets/covers/city.jpg';
      case 'beach':
        return 'assets/covers/beach.jpg';
      case 'mountain':
        return 'assets/covers/mountain.jpg';
      case 'sunset':
      default:
        return 'assets/covers/sunset.jpg';
    }
  }

  // A friendly label for the picker (e.g. 'sunset' -> 'Sunset').
  static String labelFor(String cover) {
    if (cover.isEmpty) return cover;
    return '${cover[0].toUpperCase()}${cover.substring(1)}';
  }
}
