import 'package:material_ui/material_ui.dart';
import '../../../../core/widgets/review_qr_view.dart';
import '../../../../data/models/review_card.dart';
import 'google_g_logo.dart';

enum CardPrintTheme { light, dark }

enum CardExportMode { separateFiles, combinedSheet }

/// Standard CR80 physical card ratio (85.6mm x 54mm).
const double kCr80AspectRatio = 85.6 / 54.0;

class ReviewCardFront extends StatelessWidget {
  const ReviewCardFront({super.key, required this.printTheme});

  final CardPrintTheme printTheme;

  @override
  Widget build(BuildContext context) {
    final isDark = printTheme == CardPrintTheme.dark;

    return AspectRatio(
      aspectRatio: kCr80AspectRatio,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: isDark
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1F2024), Color(0xFF0A0A0D)],
                )
              : null,
          color: isDark ? null : Colors.white,
          border: Border.all(
            color: isDark ? const Color(0xFF2E3038) : const Color(0xFFE2E8F0),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: isDark
                    ? null
                    : Border.all(color: const Color(0xFFE5E7EB)),
              ),
              alignment: Alignment.center,
              child: const GoogleGLogo(size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              'Review us on',
              style: TextStyle(
                color: isDark
                    ? const Color(0xFFD1D5DB)
                    : const Color(0xFF4B5563),
                fontSize: 13,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Google',
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF111827),
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                5,
                (_) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Icon(
                    Icons.star_rounded,
                    size: 24,
                    color: isDark
                        ? const Color(0xFFFBBF24)
                        : const Color(0xFFF59E0B),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ReviewCardBack extends StatelessWidget {
  const ReviewCardBack({
    super.key,
    required this.card,
    required this.printTheme,
  });

  final ReviewCard card;
  final CardPrintTheme printTheme;

  @override
  Widget build(BuildContext context) {
    final isDark = printTheme == CardPrintTheme.dark;

    return AspectRatio(
      aspectRatio: kCr80AspectRatio,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: isDark
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1F2024), Color(0xFF0A0A0D)],
                )
              : null,
          color: isDark ? null : Colors.white,
          border: Border.all(
            color: isDark ? const Color(0xFF2E3038) : const Color(0xFFE2E8F0),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              card.businessName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF111827),
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark
                            ? Colors.white
                            : const Color(0xFFE5E7EB),
                      ),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: LayoutBuilder(
                      builder: (_, constraints) => ReviewQrView(
                        data: card.shortLink,
                        size: constraints.biggest.shortestSide,
                        padding: const EdgeInsets.all(4),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please take a moment to give us a review!',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF111827),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              card.displayShortLink,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark
                    ? const Color(0xFF9CA3AF)
                    : const Color(0xFF6B7280),
                fontSize: 9.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
