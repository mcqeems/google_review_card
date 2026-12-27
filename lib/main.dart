import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'data/models/review_card.dart';
import 'features/add_business/presentation/add_business_screen.dart';
import 'features/card_detail/presentation/card_detail_screen.dart';
import 'features/card_preview/presentation/card_preview_screen.dart';
import 'features/cards/state/cards_controller.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/stats/presentation/stats_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

  final themeController = ThemeController();
  final cardsController = CardsController();
  await Future.wait([
    themeController.load(),
    cardsController.loadCards(),
  ]);

  runApp(
    ReviewCardApp(
      themeController: themeController,
      cardsController: cardsController,
    ),
  );
}

class ReviewCardApp extends StatelessWidget {
  const ReviewCardApp({
    super.key,
    required this.themeController,
    required this.cardsController,
  });

  final ThemeController themeController;
  final CardsController cardsController;

  void _openAddBusiness(BuildContext context) {
    final navigator = Navigator.of(context);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => AddBusinessScreen(
          cardsController: cardsController,
          onCardCreated: (ReviewCard card) {
            navigator.pushAndRemoveUntil(
              MaterialPageRoute<void>(
                builder: (detailContext) => _buildDetailScreen(
                  detailContext,
                  card,
                ),
              ),
              (route) => route.isFirst,
            );
          },
        ),
      ),
    );
  }

  void _openCardDetail(BuildContext context, ReviewCard card) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (detailContext) => _buildDetailScreen(detailContext, card),
      ),
    );
  }

  Widget _buildDetailScreen(BuildContext context, ReviewCard card) {
    return CardDetailScreen(
      cardsController: cardsController,
      kuttId: card.kuttId,
      initialCard: card,
      onOpenPreview: (selected) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CardPreviewScreen(card: selected),
          ),
        );
      },
      onOpenStats: (selected) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => StatsScreen(
              cardsController: cardsController,
              card: selected,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'ReviewCard',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeController.themeMode,
          home: Builder(
            builder: (navContext) => HomeScreen(
              cardsController: cardsController,
              themeController: themeController,
              onCreateCard: () => _openAddBusiness(navContext),
              onOpenCard: (card) => _openCardDetail(navContext, card),
            ),
          ),
        );
      },
    );
  }
}
