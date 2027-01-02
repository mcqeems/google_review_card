import 'package:flutter/foundation.dart';

@immutable
class PlaceConversionResult {
  const PlaceConversionResult({
    required this.placeId,
    required this.reviewUrl,
    required this.verification,
    required this.originalMapsUrl,
    this.inferredBusinessName,
  });

  final String placeId;
  final String reviewUrl;
  final String verification;
  final String originalMapsUrl;
  final String? inferredBusinessName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlaceConversionResult &&
          placeId == other.placeId &&
          reviewUrl == other.reviewUrl &&
          verification == other.verification &&
          originalMapsUrl == other.originalMapsUrl &&
          inferredBusinessName == other.inferredBusinessName;

  @override
  int get hashCode => Object.hash(
    placeId,
    reviewUrl,
    verification,
    originalMapsUrl,
    inferredBusinessName,
  );

  @override
  String toString() =>
      'PlaceConversionResult(placeId: $placeId, verification: $verification)';
}
