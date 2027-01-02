import 'package:material_ui/material_ui.dart';

class MapsGuideCard extends StatelessWidget {
  const MapsGuideCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      color: scheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.help_outline_rounded,
                  size: 18,
                  color: scheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Cara mengambil link:',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ExcludeSemantics(
              child: Row(
                children: [
                  const Expanded(
                    child: _StepIllustration(
                      icon: Icons.location_on_outlined,
                      badge: '1',
                      label: 'Google Maps',
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                  const Expanded(
                    child: _StepIllustration(
                      icon: Icons.share_outlined,
                      badge: '2',
                      label: 'Bagikan',
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                  const Expanded(
                    child: _StepIllustration(
                      icon: Icons.link_rounded,
                      badge: '3',
                      label: 'Salin Link',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const _StepLine(
              number: '1.',
              text: 'Buka aplikasi Google Maps, lalu cari profil bisnis kamu.',
            ),
            const SizedBox(height: 6),
            const _StepLine(
              number: '2.',
              text: 'Ketuk tombol Bagikan (Share) pada halaman bisnis.',
            ),
            const SizedBox(height: 6),
            const _StepLine(
              number: '3.',
              text: 'Pilih Salin link, lalu tempel di kolom bawah ini.',
            ),
          ],
        ),
      ),
    );
  }
}

class _StepIllustration extends StatelessWidget {
  const _StepIllustration({
    required this.icon,
    required this.badge,
    required this.label,
  });

  final IconData icon;
  final String badge;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: scheme.onPrimaryContainer, size: 24),
            ),
            Positioned(
              right: -5,
              top: -5,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    badge,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _StepLine extends StatelessWidget {
  const _StepLine({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 20),
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(
                number,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
