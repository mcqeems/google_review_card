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
}
