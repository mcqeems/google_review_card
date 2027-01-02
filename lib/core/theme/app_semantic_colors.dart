import 'package:material_ui/material_ui.dart';

@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warningContainer,
    required this.warningBorder,
    required this.warningIcon,
    required this.onWarningContainer,
    required this.chartPeak,
    required this.starAccent,
  });

  final Color successContainer;
  final Color onSuccessContainer;
  final Color warningContainer;
  final Color warningBorder;
  final Color warningIcon;
  final Color onWarningContainer;
  final Color chartPeak;
  final Color starAccent;

  static const AppSemanticColors light = AppSemanticColors(
    successContainer: Color(0xFFE6F4EA),
    onSuccessContainer: Color(0xFF137333),
    warningContainer: Color(0xFFFEF7E0),
    warningBorder: Color(0xFFF6D57E),
    warningIcon: Color(0xFFB45309),
    onWarningContainer: Color(0xFF78350F),
    chartPeak: Color(0xFF137333),
    starAccent: Color(0xFFF59E0B),
  );

  static const AppSemanticColors dark = AppSemanticColors(
    successContainer: Color(0xFF1B3B2B),
    onSuccessContainer: Color(0xFF81C995),
    warningContainer: Color(0xFF3E2D0F),
    warningBorder: Color(0xFF8C6214),
    warningIcon: Color(0xFFFCD34D),
    onWarningContainer: Color(0xFFFDE68A),
    chartPeak: Color(0xFF34D399),
    starAccent: Color(0xFFFBBF24),
  );

  static AppSemanticColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppSemanticColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  AppSemanticColors copyWith({
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warningContainer,
    Color? warningBorder,
    Color? warningIcon,
    Color? onWarningContainer,
    Color? chartPeak,
    Color? starAccent,
  }) {
    return AppSemanticColors(
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warningContainer: warningContainer ?? this.warningContainer,
      warningBorder: warningBorder ?? this.warningBorder,
      warningIcon: warningIcon ?? this.warningIcon,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      chartPeak: chartPeak ?? this.chartPeak,
      starAccent: starAccent ?? this.starAccent,
    );
  }

  @override
  AppSemanticColors lerp(
    covariant ThemeExtension<AppSemanticColors>? other,
    double t,
  ) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        t,
      )!,
      onSuccessContainer: Color.lerp(
        onSuccessContainer,
        other.onSuccessContainer,
        t,
      )!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
      warningBorder: Color.lerp(warningBorder, other.warningBorder, t)!,
      warningIcon: Color.lerp(warningIcon, other.warningIcon, t)!,
      onWarningContainer: Color.lerp(
        onWarningContainer,
        other.onWarningContainer,
        t,
      )!,
      chartPeak: Color.lerp(chartPeak, other.chartPeak, t)!,
      starAccent: Color.lerp(starAccent, other.starAccent, t)!,
    );
  }
}
