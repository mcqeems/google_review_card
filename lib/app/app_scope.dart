import 'package:material_ui/material_ui.dart';

import '../core/theme/theme_controller.dart';
import '../features/auth/state/auth_controller.dart';
import '../features/cards/state/cards_controller.dart';

/// Root dependency scope exposing shared app controllers to any descendant
/// route or modal without third-party DI packages or manual prop-drilling.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.themeController,
    required this.authController,
    required this.cardsController,
    required super.child,
  });

  final ThemeController themeController;
  final AuthController authController;
  final CardsController cardsController;

  static AppScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>();

  static AppScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'AppScope not found in widget tree.');
    return scope!;
  }

  @override
  bool updateShouldNotify(covariant AppScope oldWidget) =>
      themeController != oldWidget.themeController ||
      authController != oldWidget.authController ||
      cardsController != oldWidget.cardsController;
}
