import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Tracks the Productmate HTTP 429 cooldown (>= 60 seconds per proposal F9/T7).
class RateLimitGuard extends ChangeNotifier {
  static const int minCooldownSeconds = 60;

  Timer? _timer;
  DateTime? _unblocksAt;

  int get remainingSeconds {
    final target = _unblocksAt;
    if (target == null) return 0;
    final diff = target.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff : 0;
  }

  bool get isCoolingDown => remainingSeconds > 0;

  void triggerCooldown([int seconds = minCooldownSeconds]) {
    final enforced = seconds < minCooldownSeconds
        ? minCooldownSeconds
        : seconds;
    _unblocksAt = DateTime.now().add(Duration(seconds: enforced));
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!isCoolingDown) {
        timer.cancel();
        _timer = null;
        _unblocksAt = null;
      }
      notifyListeners();
    });
    notifyListeners();
  }

  void clear() {
    _timer?.cancel();
    _timer = null;
    _unblocksAt = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
