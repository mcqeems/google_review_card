import 'package:flutter/foundation.dart';

@immutable
class BackendLinkRecord {
  const BackendLinkRecord({
    required this.id,
    required this.kuttLinkId,
    required this.businessName,
    required this.businessAddress,
    required this.placeId,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String kuttLinkId;
  final String businessName;
  final String businessAddress;
  final String placeId;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory BackendLinkRecord.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return BackendLinkRecord(
      id: (json['id'] as String?)?.trim() ?? '',
      kuttLinkId: (json['kuttLinkId'] as String?)?.trim() ?? '',
      businessName: (json['businessName'] as String?)?.trim() ?? '',
      businessAddress: (json['businessAddress'] as String?)?.trim() ?? '',
      placeId: (json['placeId'] as String?)?.trim() ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ??
          now,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '')?.toLocal() ??
          now,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BackendLinkRecord &&
          id == other.id &&
          kuttLinkId == other.kuttLinkId &&
          businessName == other.businessName &&
          businessAddress == other.businessAddress &&
          placeId == other.placeId &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    kuttLinkId,
    businessName,
    businessAddress,
    placeId,
    createdAt,
    updatedAt,
  );

  @override
  String toString() =>
      'BackendLinkRecord(id: $id, kuttLinkId: $kuttLinkId, businessName: $businessName)';
}
