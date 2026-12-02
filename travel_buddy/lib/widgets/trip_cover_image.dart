import 'package:flutter/material.dart';
import '../models/trip.dart';
import '../utils/trip_covers.dart';

// A trip's cover: the uploaded Cloudinary photo if there is one, otherwise
// the bundled preset image.
class TripCoverImage extends StatelessWidget {
  final Trip trip;
  final double? height;
  final double? width;

  const TripCoverImage({super.key, required this.trip, this.height, this.width});

  @override
  Widget build(BuildContext context) {
    final preset = Image.asset(
      TripCovers.imageFor(trip.cover),
      height: height,
      width: width,
      fit: BoxFit.cover,
    );
    final url = trip.coverImageUrl;
    if (url == null) return preset;

    return Image.network(
      url,
      height: height,
      width: width,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stack) => preset,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : Container(height: height, width: width, color: const Color(0xFFEFF1F5)),
    );
  }
}
