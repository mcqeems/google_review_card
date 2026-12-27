import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'core/widgets/app_snackbar.dart';
import 'features/cards/state/cards_controller.dart';
import 'features/home/presentation/home_screen.dart';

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
              onCreateCard: () => AppSnackbar.info(
                navContext,
                'Alur tambah bisnis sedang disiapkan.',
              ),
              onOpenCard: (card) => AppSnackbar.info(
                navContext,
                'Membuka detail ${card.businessName}.',
              ),
            ),
          ),
        );
      },
    );
  }
}
