import 'package:flutter/foundation.dart';

@immutable
class ReviewCard {
  const ReviewCard({
    required this.kuttId,
    required this.businessName,
    required this.address,
    required this.placeId,
    required this.reviewUrl,
    required this.shortLink,
    required this.shortAddress,
    required this.visitCount,
    required this.createdAt,
    required this.updatedAt,
  });

  final String kuttId;
  final String businessName;
  final String address;
  final String placeId;
  final String reviewUrl;
  final String shortLink;
  final String shortAddress;
  final int visitCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get displayShortLink =>
      shortLink.replaceFirst(RegExp(r'^https?://'), '');

  ReviewCard copyWith({
    String? kuttId,
    String? businessName,
    String? address,
    String? placeId,
    String? reviewUrl,
    String? shortLink,
    String? shortAddress,
    int? visitCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ReviewCard(
      kuttId: kuttId ?? this.kuttId,
      businessName: businessName ?? this.businessName,
      address: address ?? this.address,
      placeId: placeId ?? this.placeId,
      reviewUrl: reviewUrl ?? this.reviewUrl,
      shortLink: shortLink ?? this.shortLink,
      shortAddress: shortAddress ?? this.shortAddress,
      visitCount: visitCount ?? this.visitCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReviewCard &&
          kuttId == other.kuttId &&
          businessName == other.businessName &&
          address == other.address &&
          placeId == other.placeId &&
          reviewUrl == other.reviewUrl &&
          shortLink == other.shortLink &&
          shortAddress == other.shortAddress &&
          visitCount == other.visitCount &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    kuttId,
    businessName,
    address,
    placeId,
    reviewUrl,
    shortLink,
    shortAddress,
    visitCount,
    createdAt,
    updatedAt,
  );

  @override
  String toString() =>
      'ReviewCard(kuttId: $kuttId, businessName: $businessName, shortLink: $shortLink)';
}
