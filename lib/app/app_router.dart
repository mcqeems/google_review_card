import 'package:material_ui/material_ui.dart';

import '../data/models/place_conversion_result.dart';
import '../data/models/review_card.dart';
import '../features/add_business/presentation/add_business_screen.dart';
import '../features/add_business/presentation/confirm_place_screen.dart';
import '../features/card_detail/presentation/card_detail_screen.dart';
import '../features/card_preview/presentation/card_preview_screen.dart';
import '../features/cards/state/cards_controller.dart';
import '../features/stats/presentation/stats_screen.dart';

/// Centralized imperative navigation helpers for ReviewCard screens.
final class AppRouter {
  const AppRouter._();

  static Future<void> openAddBusiness(
    BuildContext context, {
    required CardsController cardsController,
  }) {
    final navigator = Navigator.of(context);
    return navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AddBusinessScreen(
          cardsController: cardsController,
          onCardCreated: (ReviewCard card) {
            navigator.pushAndRemoveUntil<void>(
              MaterialPageRoute<void>(
                builder: (detailContext) => _buildCardDetail(
                  detailContext,
                  cardsController: cardsController,
                  card: card,
                ),
              ),
              (route) => route.isFirst,
            );
          },
        ),
      ),
    );
  }

  static Future<void> openConfirmPlace(
    BuildContext context, {
    required CardsController cardsController,
    required PlaceConversionResult place,
    required ValueChanged<ReviewCard> onCardCreated,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ConfirmPlaceScreen(
          cardsController: cardsController,
          place: place,
          onCardCreated: onCardCreated,
        ),
      ),
    );
  }

  static Future<void> openCardDetail(
    BuildContext context, {
    required CardsController cardsController,
    required ReviewCard card,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (detailContext) => _buildCardDetail(
          detailContext,
          cardsController: cardsController,
          card: card,
        ),
      ),
    );
  }

  static Future<void> openCardPreview(
    BuildContext context, {
    required ReviewCard card,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CardPreviewScreen(card: card),
      ),
    );
  }

  static Future<void> openStats(
    BuildContext context, {
    required CardsController cardsController,
    required ReviewCard card,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => StatsScreen(
          cardsController: cardsController,
          card: card,
        ),
      ),
    );
  }

  static Widget _buildCardDetail(
    BuildContext context, {
    required CardsController cardsController,
    required ReviewCard card,
  }) {
    return CardDetailScreen(
      cardsController: cardsController,
      kuttId: card.kuttId,
      initialCard: card,
      onOpenPreview: (selected) => openCardPreview(context, card: selected),
      onOpenStats: (selected) => openStats(
        context,
        cardsController: cardsController,
        card: selected,
      ),
    );
  }
}
