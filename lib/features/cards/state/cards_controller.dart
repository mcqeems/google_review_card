import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/utils/rate_limit_guard.dart';
import '../../../data/models/card_stats.dart';
import '../../../data/models/place_conversion_result.dart';
import '../../../data/models/review_card.dart';
import '../../../data/repositories/card_storage_repository.dart';
import '../../../data/services/kutt_api_client.dart';
import '../../../data/services/productmate_api_client.dart';

class CardsController extends ChangeNotifier {
  CardsController({
    CardStorageRepository? storage,
    ProductmateApiClient? productmateClient,
    KuttApiClient? kuttClient,
    RateLimitGuard? rateLimitGuard,
  })  : _storage = storage ?? CardStorageRepository(),
        _productmate = productmateClient ?? ProductmateApiClient(),
        _kutt = kuttClient ?? KuttApiClient(),
        rateLimitGuard = rateLimitGuard ?? RateLimitGuard();

  final CardStorageRepository _storage;
  final ProductmateApiClient _productmate;
  final KuttApiClient _kutt;
  final RateLimitGuard rateLimitGuard;

  List<ReviewCard> _cards = [];
  bool _isLoaded = false;

  List<ReviewCard> get cards => List.unmodifiable(_cards);
  bool get isLoaded => _isLoaded;

  ReviewCard? findById(String kuttId) {
    for (final card in _cards) {
      if (card.kuttId == kuttId) return card;
    }
    return null;
  }

  Future<void> loadCards() async {
    _cards = await _storage.loadCards();
    _isLoaded = true;
    notifyListeners();
  }

  Future<PlaceConversionResult> convertMapsLink(String rawInput) async {
    if (rateLimitGuard.isCoolingDown) {
      final remaining = rateLimitGuard.remainingSeconds;
      throw AppException(
        type: AppErrorType.rateLimited,
        title: 'Batas permintaan masih aktif (429)',
        message: 'Mohon tunggu sebelum mengirim permintaan konversi lagi.',
        recoveryHint: 'Coba lagi dalam $remaining detik.',
        statusCode: 429,
        retryAfterSeconds: remaining,
      );
    }

    try {
      return await _productmate.convertMapsLink(rawInput);
    } on AppException catch (e) {
      if (e.type == AppErrorType.rateLimited) {
        rateLimitGuard.triggerCooldown(e.retryAfterSeconds ?? 60);
      }
      rethrow;
    }
  }

  Future<ReviewCard> createCard({
    required PlaceConversionResult place,
    required String businessName,
    String address = '',
    String? customSlug,
  }) async {
    final cleanName = businessName.trim();
    final cleanAddress = address.trim();
    final cleanSlug = customSlug?.trim();

    final created = await _kutt.createLink(
      target: place.reviewUrl,
      customUrl: (cleanSlug == null || cleanSlug.isEmpty) ? null : cleanSlug,
      description: cleanName,
    );

    final card = ReviewCard(
      kuttId: created.id,
      businessName: cleanName,
      address: cleanAddress,
      placeId: place.placeId,
      reviewUrl: created.target.isNotEmpty ? created.target : place.reviewUrl,
      shortLink: created.link,
      shortAddress: created.address,
      visitCount: created.visitCount,
      createdAt: created.createdAt,
      updatedAt: created.updatedAt,
    );

    _cards = [card, ..._cards.where((c) => c.kuttId != card.kuttId)];
    await _storage.saveCards(_cards);
    notifyListeners();
    return card;
  }

  Future<ReviewCard> updateCardTarget({
    required ReviewCard card,
    required String newReviewUrl,
    String? newPlaceId,
  }) async {
    final updated = await _kutt.updateLinkTarget(
      id: card.kuttId,
      target: newReviewUrl.trim(),
      address: card.shortAddress,
      description: card.businessName,
    );

    final nextCard = card.copyWith(
      reviewUrl:
          updated.target.isNotEmpty ? updated.target : newReviewUrl.trim(),
      placeId: (newPlaceId != null && newPlaceId.isNotEmpty)
          ? newPlaceId
          : card.placeId,
      shortLink: updated.link.isNotEmpty ? updated.link : card.shortLink,
      shortAddress:
          updated.address.isNotEmpty ? updated.address : card.shortAddress,
      visitCount: updated.visitCount,
      updatedAt: updated.updatedAt,
    );

    _cards = _cards
        .map((item) => item.kuttId == card.kuttId ? nextCard : item)
        .toList();
    await _storage.saveCards(_cards);
    notifyListeners();
    return nextCard;
  }

  Future<CardStats> refreshCardStats(ReviewCard card) async {
    final stats = await _kutt.fetchStats(card.kuttId);

    final nextCard = card.copyWith(
      visitCount: stats.totalVisits,
      updatedAt: stats.updatedAt,
    );

    _cards = _cards
        .map((item) => item.kuttId == card.kuttId ? nextCard : item)
        .toList();
    await _storage.saveCards(_cards);
    notifyListeners();
    return stats;
  }

  Future<void> deleteCard(ReviewCard card) async {
    try {
      await _kutt.deleteLink(card.kuttId);
    } on AppException catch (e) {
      // If already deleted remotely on Kutt panel, remove stale local card too.
      if (e.type != AppErrorType.linkNotFound) {
        rethrow;
      }
    }

    _cards = _cards.where((item) => item.kuttId != card.kuttId).toList();
    await _storage.saveCards(_cards);
    notifyListeners();
  }

  @override
  void dispose() {
    rateLimitGuard.dispose();
    _productmate.dispose();
    _kutt.dispose();
    super.dispose();
  }
}
