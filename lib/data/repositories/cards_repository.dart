import '../../core/errors/app_error.dart';
import '../models/backend_link_record.dart';
import '../models/card_stats.dart';
import '../models/place_conversion_result.dart';
import '../models/review_card.dart';
import '../services/backend_links_api_client.dart';
import '../services/kutt_api_client.dart';
import '../services/productmate_api_client.dart';

abstract interface class CardsRepository {
  Future<List<BackendLinkRecord>> listUserLinks(String token);

  /// Hydrates one backend link record from Kutt. Returns `null` when Kutt
  /// reports 404 so callers can skip missing remote links cleanly.
  Future<ReviewCard?> hydrateLink(BackendLinkRecord record);

  Future<PlaceConversionResult> convertMapsLink(String rawInput);

  Future<ReviewCard> createCard({
    required String token,
    required PlaceConversionResult place,
    required String businessName,
    String address = '',
    String? customSlug,
  });

  Future<ReviewCard> updateCardTarget({
    required String token,
    required ReviewCard card,
    required String newReviewUrl,
    String? newPlaceId,
    void Function(ReviewCard updatedCard)? onKuttUpdated,
  });

  Future<CardStats> fetchCardStats(String kuttId);

  Future<void> deleteCard({required String token, required String kuttId});

  void dispose();
}

class RemoteCardsRepository implements CardsRepository {
  RemoteCardsRepository({
    BackendLinksApiClient? backendLinksClient,
    ProductmateApiClient? productmateClient,
    KuttApiClient? kuttClient,
  }) : _backendLinks = backendLinksClient ?? BackendLinksApiClient(),
       _productmate = productmateClient ?? ProductmateApiClient(),
       _kutt = kuttClient ?? KuttApiClient();

  final BackendLinksApiClient _backendLinks;
  final ProductmateApiClient _productmate;
  final KuttApiClient _kutt;

  @override
  Future<List<BackendLinkRecord>> listUserLinks(String token) =>
      _backendLinks.listLinks(token);

  @override
  Future<ReviewCard?> hydrateLink(BackendLinkRecord record) async {
    try {
      final kuttLink = await _kutt.fetchLinkById(record.kuttLinkId);
      final description = kuttLink.description?.trim() ?? '';
      return ReviewCard(
        kuttId: record.kuttLinkId,
        businessName: record.businessName.isNotEmpty
            ? record.businessName
            : (description.isNotEmpty ? description : 'Tanpa Nama'),
        address: record.businessAddress,
        placeId: record.placeId,
        reviewUrl: kuttLink.target,
        shortLink: kuttLink.link,
        shortAddress: kuttLink.address,
        visitCount: kuttLink.visitCount,
        createdAt: record.createdAt,
        updatedAt: kuttLink.updatedAt,
      );
    } on AppException catch (e) {
      if (e.type == AppErrorType.linkNotFound) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<PlaceConversionResult> convertMapsLink(String rawInput) =>
      _productmate.convertMapsLink(rawInput);

  @override
  Future<ReviewCard> createCard({
    required String token,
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

    try {
      final savedRow = await _backendLinks.createLink(
        token: token,
        kuttLinkId: created.id,
        businessName: cleanName,
        businessAddress: cleanAddress,
        placeId: place.placeId,
      );

      return ReviewCard(
        kuttId: created.id,
        businessName: savedRow.businessName.isNotEmpty
            ? savedRow.businessName
            : cleanName,
        address: savedRow.businessAddress,
        placeId: savedRow.placeId.isNotEmpty ? savedRow.placeId : place.placeId,
        reviewUrl: created.target.isNotEmpty ? created.target : place.reviewUrl,
        shortLink: created.link,
        shortAddress: created.address,
        visitCount: created.visitCount,
        createdAt: savedRow.createdAt,
        updatedAt: created.updatedAt,
      );
    } catch (_) {
      // Best-effort rollback of the Kutt link so Kutt and Postgres stay in sync.
      try {
        await _kutt.deleteLink(created.id);
      } catch (_) {}
      rethrow;
    }
  }

  @override
  Future<ReviewCard> updateCardTarget({
    required String token,
    required ReviewCard card,
    required String newReviewUrl,
    String? newPlaceId,
    void Function(ReviewCard updatedCard)? onKuttUpdated,
  }) async {
    final trimmedUrl = newReviewUrl.trim();
    final updated = await _kutt.updateLinkTarget(
      id: card.kuttId,
      target: trimmedUrl,
      address: card.shortAddress,
      description: card.businessName,
    );

    final nextCard = card.copyWith(
      reviewUrl: updated.target.isNotEmpty ? updated.target : trimmedUrl,
      placeId: (newPlaceId != null && newPlaceId.isNotEmpty)
          ? newPlaceId
          : card.placeId,
      shortLink: updated.link.isNotEmpty ? updated.link : card.shortLink,
      shortAddress: updated.address.isNotEmpty
          ? updated.address
          : card.shortAddress,
      visitCount: updated.visitCount,
      updatedAt: updated.updatedAt,
    );

    onKuttUpdated?.call(nextCard);

    if (newPlaceId != null && newPlaceId.isNotEmpty) {
      await _backendLinks.updateLink(
        token: token,
        kuttLinkId: card.kuttId,
        placeId: newPlaceId,
      );
    }

    return nextCard;
  }

  @override
  Future<CardStats> fetchCardStats(String kuttId) => _kutt.fetchStats(kuttId);

  @override
  Future<void> deleteCard({
    required String token,
    required String kuttId,
  }) async {
    try {
      await _kutt.deleteLink(kuttId);
    } on AppException catch (e) {
      if (e.type != AppErrorType.linkNotFound) {
        rethrow;
      }
    }

    await _backendLinks.deleteLink(token: token, kuttLinkId: kuttId);
  }

  @override
  void dispose() {
    _backendLinks.dispose();
    _productmate.dispose();
    _kutt.dispose();
  }
}
