import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/utils/rate_limit_guard.dart';
import '../../../data/models/card_stats.dart';
import '../../../data/models/place_conversion_result.dart';
import '../../../data/models/review_card.dart';
import '../../../data/repositories/cards_repository.dart';

enum HydrationPhase { idle, fetchingList, hydratingKutt }

@immutable
class HydrationProgress {
  const HydrationProgress({
    required this.phase,
    this.currentStep = 0,
    this.totalSteps = 0,
    this.currentBusinessName,
    this.skippedMissingCount = 0,
    this.error,
  });

  const HydrationProgress.idle({this.skippedMissingCount = 0, this.error})
    : phase = HydrationPhase.idle,
      currentStep = 0,
      totalSteps = 0,
      currentBusinessName = null;

  const HydrationProgress.fetchingList()
    : phase = HydrationPhase.fetchingList,
      currentStep = 0,
      totalSteps = 0,
      currentBusinessName = null,
      skippedMissingCount = 0,
      error = null;

  const HydrationProgress.hydrating({
    required this.currentStep,
    required this.totalSteps,
    this.currentBusinessName,
  }) : phase = HydrationPhase.hydratingKutt,
       skippedMissingCount = 0,
       error = null;

  final HydrationPhase phase;
  final int currentStep;
  final int totalSteps;
  final String? currentBusinessName;
  final int skippedMissingCount;
  final AppException? error;

  bool get isLoading => phase != HydrationPhase.idle;

  /// Returns `null` while querying the DB list (indeterminate), and a
  /// determinate `0.0..1.0` fraction matching the exact synchronous Kutt step.
  double? get progress {
    if (phase != HydrationPhase.hydratingKutt || totalSteps <= 0) return null;
    return (currentStep / totalSteps).clamp(0.0, 1.0);
  }
}

class CardsController extends ChangeNotifier {
  CardsController({
    required this.tokenProvider,
    this.onUnauthorized,
    CardsRepository? repository,
    RateLimitGuard? rateLimitGuard,
  }) : _repository = repository ?? RemoteCardsRepository(),
       rateLimitGuard = rateLimitGuard ?? RateLimitGuard();

  final String? Function() tokenProvider;
  final Future<void> Function()? onUnauthorized;
  final CardsRepository _repository;
  final RateLimitGuard rateLimitGuard;

  List<ReviewCard> _cards = const [];
  bool _isLoaded = false;
  HydrationProgress _hydration = const HydrationProgress.idle();
  int _loadGeneration = 0;

  List<ReviewCard> get cards => List.unmodifiable(_cards);
  bool get isLoaded => _isLoaded;
  HydrationProgress get hydration => _hydration;

  ReviewCard? findById(String kuttId) {
    for (final card in _cards) {
      if (card.kuttId == kuttId) return card;
    }
    return null;
  }

  String _requireToken() {
    final token = tokenProvider();
    if (token == null || token.trim().isEmpty) {
      throw const AppException(
        type: AppErrorType.authUnauthorized,
        title: 'Belum login',
        message: 'Anda perlu masuk terlebih dahulu untuk mengakses data kartu.',
        statusCode: 401,
      );
    }
    return token.trim();
  }

  Future<void> _handleAuthIfNeeded(AppException error) async {
    if (error.type == AppErrorType.authUnauthorized) {
      await onUnauthorized?.call();
    }
  }

  void _replaceCard(ReviewCard updated) {
    _cards = _cards
        .map((item) => item.kuttId == updated.kuttId ? updated : item)
        .toList();
    notifyListeners();
  }

  /// Fetches the authenticated user's link records from PostgreSQL, then
  /// iterates sequentially (1..N) over Kutt's per-ID endpoint so the Material 3
  /// Circular Wavy Progress Indicator updates at each exact iteration.
  Future<int> loadCards() async {
    final generation = ++_loadGeneration;
    _hydration = const HydrationProgress.fetchingList();
    notifyListeners();

    try {
      final token = _requireToken();
      final dbLinks = await _repository.listUserLinks(token);
      if (generation != _loadGeneration) return 0;

      if (dbLinks.isEmpty) {
        _cards = const [];
        _isLoaded = true;
        _hydration = const HydrationProgress.idle();
        notifyListeners();
        return 0;
      }

      final hydrated = <ReviewCard>[];
      var skippedMissing = 0;

      for (var i = 0; i < dbLinks.length; i++) {
        if (generation != _loadGeneration) return 0;
        final row = dbLinks[i];
        _hydration = HydrationProgress.hydrating(
          currentStep: i + 1,
          totalSteps: dbLinks.length,
          currentBusinessName: row.businessName,
        );
        notifyListeners();

        final card = await _repository.hydrateLink(row);
        if (generation != _loadGeneration) return 0;

        if (card == null) {
          skippedMissing++;
          continue;
        }
        hydrated.add(card);
      }

      if (generation != _loadGeneration) return 0;

      _cards = hydrated;
      _isLoaded = true;
      _hydration = HydrationProgress.idle(skippedMissingCount: skippedMissing);
      notifyListeners();
      return skippedMissing;
    } on AppException catch (e) {
      if (generation != _loadGeneration) return 0;
      _isLoaded = true;
      _hydration = HydrationProgress.idle(error: e);
      notifyListeners();
      await _handleAuthIfNeeded(e);
      rethrow;
    } catch (_) {
      if (generation != _loadGeneration) return 0;
      const fallback = AppException(
        type: AppErrorType.unknown,
        title: 'Gagal memuat kartu',
        message: 'Terjadi kesalahan saat menyinkronkan data kartu.',
        recoveryHint: 'Tekan tombol segarkan untuk mencoba lagi.',
      );
      _isLoaded = true;
      _hydration = const HydrationProgress.idle(error: fallback);
      notifyListeners();
      throw fallback;
    }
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
      return await _repository.convertMapsLink(rawInput);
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
    final token = _requireToken();
    try {
      final card = await _repository.createCard(
        token: token,
        place: place,
        businessName: businessName,
        address: address,
        customSlug: customSlug,
      );
      _cards = [card, ..._cards.where((c) => c.kuttId != card.kuttId)];
      _isLoaded = true;
      notifyListeners();
      return card;
    } on AppException catch (e) {
      await _handleAuthIfNeeded(e);
      rethrow;
    }
  }

  Future<ReviewCard> updateCardTarget({
    required ReviewCard card,
    required String newReviewUrl,
    String? newPlaceId,
  }) async {
    final token = _requireToken();
    try {
      final nextCard = await _repository.updateCardTarget(
        token: token,
        card: card,
        newReviewUrl: newReviewUrl,
        newPlaceId: newPlaceId,
        onKuttUpdated: _replaceCard,
      );
      return nextCard;
    } on AppException catch (e) {
      await _handleAuthIfNeeded(e);
      rethrow;
    }
  }

  Future<CardStats> refreshCardStats(ReviewCard card) async {
    final stats = await _repository.fetchCardStats(card.kuttId);

    _replaceCard(
      card.copyWith(visitCount: stats.totalVisits, updatedAt: stats.updatedAt),
    );
    return stats;
  }

  Future<void> deleteCard(ReviewCard card) async {
    final token = _requireToken();
    try {
      await _repository.deleteCard(token: token, kuttId: card.kuttId);
    } on AppException catch (e) {
      await _handleAuthIfNeeded(e);
      rethrow;
    }

    _cards = _cards.where((item) => item.kuttId != card.kuttId).toList();
    notifyListeners();
  }

  void clear() {
    _loadGeneration++;
    _cards = const [];
    _isLoaded = false;
    _hydration = const HydrationProgress.idle();
    notifyListeners();
  }

  @override
  void dispose() {
    rateLimitGuard.dispose();
    _repository.dispose();
    super.dispose();
  }
}
