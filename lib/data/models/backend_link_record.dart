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
}
