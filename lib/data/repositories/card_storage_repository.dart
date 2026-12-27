import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/review_card.dart';

class CardStorageRepository {
  CardStorageRepository({SharedPreferencesAsync? preferences})
      : _prefs = preferences ?? SharedPreferencesAsync();

  static const String _storageKey = 'review_cards_v1';

  final SharedPreferencesAsync _prefs;

  Future<List<ReviewCard>> loadCards() async {
    final raw = await _prefs.getString(_storageKey);
    if (raw == null || raw.trim().isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final cards = decoded
          .whereType<Map<String, dynamic>>()
          .map(ReviewCard.fromJson)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return cards;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCards(List<ReviewCard> cards) async {
    final encoded = jsonEncode(cards.map((c) => c.toJson()).toList());
    await _prefs.setString(_storageKey, encoded);
  }
}
