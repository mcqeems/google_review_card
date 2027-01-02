import 'package:material_ui/material_ui.dart';

import '../../data/models/review_card.dart';

/// Shared delete confirmation dialog used by HomeScreen and CardDetailScreen.
Future<bool> showConfirmDeleteCardDialog(
  BuildContext context,
  ReviewCard card,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final scheme = Theme.of(dialogContext).colorScheme;
      return AlertDialog(
        title: const Text('Hapus Kartu?'),
        content: Text(
          'Kartu "${card.businessName}" dan short link ${card.displayShortLink} akan dihapus permanen dari server Kutt dan akun Anda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('confirm_delete_card_button'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(64, 48),
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      );
    },
  );
  return confirmed == true;
}
