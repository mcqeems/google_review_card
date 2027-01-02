import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Material 3 Expressive circular wavy progress indicator supporting both
/// determinate (`value` in `0.0..1.0`) and indeterminate (`value == null`) modes.
///
/// Renders a smoothly animated sinusoidal active arc with rounded stroke caps,
/// continuous wave phase motion, and a Material 3 track gap separating the
/// active wavy arc from the circular background track.
class CircularWavyProgressIndicator extends StatefulWidget {
  const CircularWavyProgressIndicator({
    super.key,
    this.value,
    this.size = 96,
    this.strokeWidth = 6,
    this.waveCount = 10,
    this.waveAmplitude = 3.2,
    this.trackGap = 6,
    this.activeColor,
    this.trackColor,
    this.center,
    this.semanticsLabel,
  });

  /// Determinate progress from `0.0` to `1.0`, or `null` for indeterminate.
  final double? value;
  final double size;
  final double strokeWidth;
  final int waveCount;
  final double waveAmplitude;
  final double trackGap;
  final Color? activeColor;
  final Color? trackColor;
  final Widget? center;
  final String? semanticsLabel;

  @override
  State<CircularWavyProgressIndicator> createState() =>
      _CircularWavyProgressIndicatorState();
}

class _CircularWavyProgressIndicatorState
    extends State<CircularWavyProgressIndicator>
    with TickerProviderStateMixin {
  late final AnimationController _waveController;
  late final AnimationController _spinController;
  late final AnimationController _progressController;
  late Animation<double> _progressAnimation;
  double _displayedProgress = 0;
  bool _animationsDisabled = false;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _displayedProgress = (widget.value ?? 0).clamp(0.0, 1.0);
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _progressAnimation = AlwaysStoppedAnimation<double>(_displayedProgress);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animationsDisabled = MediaQuery.disableAnimationsOf(context);
    _syncAmbientAnimations();
  }

  void _syncAmbientAnimations() {
    if (_animationsDisabled) {
      if (_waveController.isAnimating) _waveController.stop();
      if (_spinController.isAnimating) _spinController.stop();
      return;
    }

    if (!_waveController.isAnimating) {
      unawaited(_waveController.repeat());
    }
    if (widget.value == null) {
      if (!_spinController.isAnimating) {
        unawaited(_spinController.repeat());
      }
    } else if (_spinController.isAnimating) {
      _spinController.stop();
    }
  }

  @override
  void didUpdateWidget(covariant CircularWavyProgressIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAmbientAnimations();

    if (widget.value == null) {
      return;
    }

    final target = widget.value!.clamp(0.0, 1.0);
    if ((target - _displayedProgress).abs() > 0.0001) {
      final begin = _progressAnimation.value;
      _displayedProgress = target;
      if (_animationsDisabled) {
        _progressAnimation = AlwaysStoppedAnimation<double>(target);
      } else {
        _progressAnimation = Tween<double>(begin: begin, end: target).animate(
          CurvedAnimation(
            parent: _progressController,
            curve: Curves.easeOutCubic,
          ),
        );
        _progressController.reset();
        unawaited(_progressController.forward());
      }
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    _spinController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final activeColor = widget.activeColor ?? scheme.primary;
    final trackColor = widget.trackColor ?? scheme.secondaryContainer;
    final isIndeterminate = widget.value == null;

    return Semantics(
      label: widget.semanticsLabel ?? 'Memuat data',
      value: widget.value != null
          ? '${(widget.value!.clamp(0.0, 1.0) * 100).round()}%'
          : null,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _waveController,
            _spinController,
            _progressController,
          ]),
          builder: (context, child) {
            final phase = _waveController.value * 2 * math.pi;
            final double startAngle;
            final double sweepProgress;

            if (isIndeterminate) {
              final spin = _spinController.value;
              startAngle = -math.pi / 2 + spin * 2 * math.pi;
              // Smooth breathing sweep between 22% and 68% of the ring.
              sweepProgress = 0.45 + 0.23 * math.sin(spin * 2 * math.pi);
            } else {
              startAngle = -math.pi / 2;
              sweepProgress = _progressAnimation.value.clamp(0.0, 1.0);
            }

            return Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size.square(widget.size),
                  painter: _CircularWavyPainter(
                    startAngle: startAngle,
                    progress: sweepProgress,
                    phase: phase,
                    strokeWidth: widget.strokeWidth,
                    waveCount: widget.waveCount,
                    waveAmplitude: widget.waveAmplitude,
                    trackGap: widget.trackGap,
                    activeColor: activeColor,
                    trackColor: trackColor,
                    isIndeterminate: isIndeterminate,
                  ),
                ),
                ?child,
              ],
            );
          },
          child: widget.center != null
              ? ExcludeSemantics(
                  excluding: widget.value != null,
                  child: widget.center,
                )
              : null,
        ),
      ),
    );
  }
}

class _CircularWavyPainter extends CustomPainter {
  const _CircularWavyPainter({
    required this.startAngle,
    required this.progress,
    required this.phase,
    required this.strokeWidth,
    required this.waveCount,
    required this.waveAmplitude,
    required this.trackGap,
    required this.activeColor,
    required this.trackColor,
    required this.isIndeterminate,
  });

  final double startAngle;
  final double progress;
  final double phase;
  final double strokeWidth;
  final int waveCount;
  final double waveAmplitude;
  final double trackGap;
  final Color activeColor;
  final Color trackColor;
  final bool isIndeterminate;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius =
        (math.min(size.width, size.height) / 2) - strokeWidth - waveAmplitude;
    if (baseRadius <= 4) return;

    final activeSweep = (progress * 2 * math.pi).clamp(0.0, 2 * math.pi);
    final gapAngle = (trackGap + strokeWidth) / baseRadius;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    // 1. Draw the inactive circular track with M3 gaps at both ends.
    final trackRect = Rect.fromCircle(center: center, radius: baseRadius);
    if (activeSweep <= 0.001) {
      canvas.drawCircle(center, baseRadius, trackPaint);
    } else {
      final remainingSweep = (2 * math.pi) - activeSweep - (2 * gapAngle);
      if (remainingSweep > 0.04) {
        canvas.drawArc(
          trackRect,
          startAngle + activeSweep + gapAngle,
          remainingSweep,
          false,
          trackPaint,
        );
      }
    }

    if (activeSweep <= 0.001) return;

    // 2. Smoothly ramp amplitude near 0% and 100% (M3 Expressive behavior).
    final double amplitudeScale;
    if (isIndeterminate) {
      amplitudeScale = 1.0;
    } else if (progress < 0.08) {
      amplitudeScale = (progress / 0.08).clamp(0.25, 1.0);
    } else if (progress > 0.96) {
      amplitudeScale = ((1.0 - progress) / 0.04).clamp(0.35, 1.0);
    } else {
      amplitudeScale = 1.0;
    }
    final effectiveAmp = waveAmplitude * amplitudeScale;

    // 3. Sample points along the active circular sinusoidal path.
    final steps = math.max(36, (activeSweep / (2 * math.pi) * 220).round());
    final path = Path();

    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final theta = startAngle + activeSweep * t;
      // Gentle envelope at arc tips keeps rounded stroke caps visually centered.
      final edgeEnvelope = progress >= 0.995
          ? 1.0
          : math.sin(math.pi * t).clamp(0.0, 1.0);
      final localAmp =
          effectiveAmp * (0.35 + 0.65 * math.pow(edgeEnvelope, 0.45));
      final r = baseRadius + localAmp * math.sin(waveCount * theta - phase);
      final x = center.dx + r * math.cos(theta);
      final y = center.dy + r * math.sin(theta);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, activePaint);
  }

  @override
  bool shouldRepaint(covariant _CircularWavyPainter oldDelegate) =>
      oldDelegate.startAngle != startAngle ||
      oldDelegate.progress != progress ||
      oldDelegate.phase != phase ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.waveCount != waveCount ||
      oldDelegate.waveAmplitude != waveAmplitude ||
      oldDelegate.trackGap != trackGap ||
      oldDelegate.isIndeterminate != isIndeterminate;
}
