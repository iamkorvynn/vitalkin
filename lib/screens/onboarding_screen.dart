import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

/// First-run walkthrough matching the VitalKin Stitch clinical design.
/// The app starts completely empty afterwards — no seed or demo data.
class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;

  const OnboardingScreen({super.key, required this.onDone});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  static const _slides = [
    (
      title: 'Your family\'s health, in one place',
      body: 'Add the people you care for — parents, grandparents, kids, '
          'yourself — and keep their vitals and care notes in one calm, '
          'secure place.',
      icon: Icons.family_restroom_rounded,
    ),
    (
      title: 'Log vitals in seconds',
      body: 'Record blood pressure, blood sugar and weight with unmistakable '
          'numerals and clear range labels when values need attention.',
      icon: Icons.monitor_heart_rounded,
    ),
    (
      title: 'Spot trends & never miss a dose',
      body: 'See vital trends early with clinical charts, schedule on-device '
          'medicine reminders, and export doctor-ready PDF or CSV reports.',
      icon: Icons.insights_rounded,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _nextSlide() {
    if (_page < _slides.length - 1) {
      final reduce = AppMotion.reduceMotion(context);
      if (reduce) {
        _controller.jumpToPage(_page + 1);
      } else {
        _controller.animateToPage(
          _page + 1,
          duration: AppMotion.transition,
          curve: Curves.easeOutCubic,
        );
      }
    } else {
      widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    final isLast = _page == _slides.length - 1;

    return Theme(
      data: AppTheme.light(),
      child: Scaffold(
        backgroundColor: AppColors.surfaceCard,
        body: SafeArea(
          child: Column(
            children: [
              // Top bar: VitalKin brand mark + Skip
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const VitalKinBrandMark(),
                    PressableScale(
                      onTap: widget.onDone,
                      child: TextButton(
                        onPressed: widget.onDone,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                        ),
                        child: const Text(
                          'Skip',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Slide viewport
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (index) => setState(() => _page = index),
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final illusHeight =
                            (constraints.maxHeight * 0.44).clamp(130.0, 240.0);
                        return SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Framed clinical illustration card
                                Container(
                                  width: double.infinity,
                                  constraints:
                                      const BoxConstraints(maxWidth: 300),
                                  height: illusHeight,
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceMetric,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.outlineVariant
                                          .withValues(alpha: 0.35),
                                    ),
                                  ),
                                  padding: const EdgeInsets.all(18),
                                  child: TweenAnimationBuilder<double>(
                                    key: ValueKey('illus-$index'),
                                    tween: Tween(
                                      begin: reduce ? 1.0 : 0.0,
                                      end: 1.0,
                                    ),
                                    duration: AppMotion.effective(
                                      context,
                                      const Duration(milliseconds: 520),
                                    ),
                                    curve: Curves.easeOutCubic,
                                    builder: (context, progress, _) {
                                      return CustomPaint(
                                        painter: _OnboardingIllustrationPainter(
                                          slideIndex: index,
                                          progress: progress,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 20),
                                // Expanding dot indicators
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children:
                                      List.generate(_slides.length, (dotIndex) {
                                    final active = dotIndex == _page;
                                    return AnimatedContainer(
                                      duration: AppMotion.effective(
                                        context,
                                        const Duration(milliseconds: 260),
                                      ),
                                      curve: Curves.easeOutCubic,
                                      margin: const EdgeInsets.symmetric(
                                          horizontal: 4),
                                      width: active ? 26 : 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: active
                                            ? AppColors.primary
                                            : AppColors.surfaceContainerHigh,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                    );
                                  }),
                                ),
                                const SizedBox(height: 18),
                                _animatedCopy(
                                  key: ValueKey('title-$index'),
                                  reduce: reduce,
                                  delayMs: 0,
                                  child: Text(
                                    slide.title,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 23,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                      letterSpacing: -0.4,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _animatedCopy(
                                  key: ValueKey('body-$index'),
                                  reduce: reduce,
                                  delayMs: 60,
                                  child: Text(
                                    slide.body,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      color: AppColors.textSecondary,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              // Footer CTAs + medical disclaimer
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Column(
                  children: [
                    PressableScale(
                      onTap: widget.onDone,
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: widget.onDone,
                          child: const Text('Get started'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    AnimatedSize(
                      duration: AppMotion.effective(context, AppMotion.micro),
                      curve: Curves.easeOutCubic,
                      child: isLast
                          ? const SizedBox.shrink()
                          : PressableScale(
                              onTap: _nextSlide,
                              child: SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  onPressed: _nextSlide,
                                  child: const Text('Next'),
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(height: 10),
                    const VitalKinDisclaimer(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _animatedCopy({
    required Key key,
    required bool reduce,
    required int delayMs,
    required Widget child,
  }) {
    if (reduce) return KeyedSubtree(key: key, child: child);
    return child
        .animate(key: key)
        .fadeIn(
          delay: Duration(milliseconds: delayMs),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        )
        .slideY(
          begin: 0.08,
          end: 0,
          delay: Duration(milliseconds: delayMs),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
  }
}

/// Custom clinical vector illustrations recolored to VitalKin's teal palette.
class _OnboardingIllustrationPainter extends CustomPainter {
  final int slideIndex;
  final double progress;

  _OnboardingIllustrationPainter({
    required this.slideIndex,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (slideIndex == 0) {
      _paintFamilyPulse(canvas, size);
    } else if (slideIndex == 1) {
      _paintVitalMonitor(canvas, size);
    } else {
      _paintTrendAndMedicine(canvas, size);
    }
  }

  void _paintFamilyPulse(Canvas canvas, Size size) {
    final cy = size.height * 0.5;
    final leftX = size.width * 0.18;
    final midX = size.width * 0.5;
    final rightX = size.width * 0.82;

    // Animated ECG pulse line connecting the three family nodes
    final pulse = Path()
      ..moveTo(leftX - 36, cy)
      ..lineTo(leftX + 26, cy)
      ..lineTo(leftX + 36, cy - 22)
      ..lineTo(leftX + 46, cy + 18)
      ..lineTo(leftX + 54, cy)
      ..lineTo(midX - 24, cy)
      ..moveTo(midX + 24, cy)
      ..lineTo(rightX - 54, cy)
      ..lineTo(rightX - 44, cy - 20)
      ..lineTo(rightX - 34, cy + 16)
      ..lineTo(rightX - 24, cy)
      ..lineTo(rightX + 36, cy);

    final pulsePaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final metric in pulse.computeMetrics()) {
      final seg = metric.extractPath(0, metric.length * progress);
      canvas.drawPath(seg, pulsePaint);
    }

    // Three family member avatar medallions
    final nodes = [
      (Offset(leftX, cy), 24.0, AppColors.secondaryContainer),
      (Offset(midX, cy), 28.0, AppColors.primaryContainer),
      (Offset(rightX, cy), 24.0, AppColors.secondaryContainer),
    ];

    for (var i = 0; i < nodes.length; i++) {
      final (center, radius, fill) = nodes[i];
      final nodeScale = ((progress - i * 0.12) / 0.6).clamp(0.0, 1.0);
      final r = radius * (0.7 + 0.3 * nodeScale);

      canvas.drawCircle(
        center,
        r + 5,
        Paint()..color = AppColors.primary.withValues(alpha: 0.10 * nodeScale),
      );
      canvas.drawCircle(center, r, Paint()..color = fill);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );

      // Minimal silhouette head & shoulders inside medallion
      final personPaint = Paint()..color = AppColors.onPrimaryContainer;
      canvas.drawCircle(
        Offset(center.dx, center.dy - r * 0.2),
        r * 0.24,
        personPaint,
      );
      final shoulders = Path()
        ..addArc(
          Rect.fromCenter(
            center: Offset(center.dx, center.dy + r * 0.42),
            width: r * 0.9,
            height: r * 0.68,
          ),
          math.pi,
          math.pi,
        );
      canvas.drawPath(shoulders, personPaint);
    }
  }

  void _paintVitalMonitor(Canvas canvas, Size size) {
    final cardRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.5),
        width: size.width * 0.82,
        height: size.height * 0.72,
      ),
      const Radius.circular(16),
    );
    canvas.drawRRect(cardRect, Paint()..color = AppColors.surfaceCard);
    canvas.drawRRect(
      cardRect,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Three animated clinical range bars
    final rows = [
      (0.32, 0.78, AppColors.primary),
      (0.50, 0.62, AppColors.normalDot),
      (0.68, 0.85, AppColors.watchDot),
    ];
    for (final (yFrac, fillFrac, color) in rows) {
      final y = size.height * yFrac;
      final startX = size.width * 0.18;
      final fullW = size.width * 0.64;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(startX, y - 5, fullW, 10),
          const Radius.circular(999),
        ),
        Paint()..color = AppColors.surfaceMetric,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(startX, y - 5, fullW * fillFrac * progress, 10),
          const Radius.circular(999),
        ),
        Paint()..color = color,
      );
      canvas.drawCircle(
        Offset(startX - 12, y),
        4.5,
        Paint()..color = color,
      );
    }
  }

  void _paintTrendAndMedicine(Canvas canvas, Size size) {
    // Soft normal-range band
    final band = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.1,
        size.height * 0.34,
        size.width * 0.8,
        size.height * 0.32,
      ),
      const Radius.circular(10),
    );
    canvas.drawRRect(
      band,
      Paint()..color = AppColors.primaryContainer.withValues(alpha: 0.45),
    );

    // Smooth clinical trend curve
    final points = [
      Offset(size.width * 0.14, size.height * 0.62),
      Offset(size.width * 0.32, size.height * 0.50),
      Offset(size.width * 0.50, size.height * 0.55),
      Offset(size.width * 0.68, size.height * 0.42),
      Offset(size.width * 0.86, size.height * 0.38),
    ];

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    final metric = path.computeMetrics().first;
    final drawn = metric.extractPath(0, metric.length * progress);
    canvas.drawPath(
      drawn,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (var i = 0; i < points.length; i++) {
      final threshold = i / (points.length - 1);
      if (progress >= threshold) {
        canvas.drawCircle(points[i], 5.5, Paint()..color = Colors.white);
        canvas.drawCircle(points[i], 3.8, Paint()..color = AppColors.primary);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _OnboardingIllustrationPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.slideIndex != slideIndex;
}
