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

  Map<String, dynamic> toJson() => {
        'kuttId': kuttId,
        'businessName': businessName,
        'address': address,
        'placeId': placeId,
        'reviewUrl': reviewUrl,
        'shortLink': shortLink,
        'shortAddress': shortAddress,
        'visitCount': visitCount,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory ReviewCard.fromJson(Map<String, dynamic> json) {
    return ReviewCard(
      kuttId: json['kuttId'] as String? ?? '',
      businessName: json['businessName'] as String? ?? 'Tanpa Nama',
      address: json['address'] as String? ?? '',
      placeId: json['placeId'] as String? ?? '',
      reviewUrl: json['reviewUrl'] as String? ?? '',
      shortLink: json['shortLink'] as String? ?? '',
      shortAddress: json['shortAddress'] as String? ?? '',
      visitCount: (json['visitCount'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
