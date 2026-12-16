import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../health_logic.dart';
import '../models.dart';
import '../theme/app_theme.dart';

/// Semantic color bundle for a vital reading status.
class VitalStatusColors {
  final Color fg;
  final Color dot;
  final Color bg;
  final Color border;

  const VitalStatusColors({
    required this.fg,
    required this.dot,
    required this.bg,
    required this.border,
  });

  factory VitalStatusColors.fromFlags({
    required bool isGood,
    required bool isWarning,
  }) {
    if (isGood) {
      return const VitalStatusColors(
        fg: AppColors.normalFg,
        dot: AppColors.normalDot,
        bg: AppColors.normalBg,
        border: AppColors.normalBorder,
      );
    }
    if (isWarning) {
      return const VitalStatusColors(
        fg: AppColors.watchFg,
        dot: AppColors.watchDot,
        bg: AppColors.watchBg,
        border: AppColors.watchBorder,
      );
    }
    return const VitalStatusColors(
      fg: AppColors.highFg,
      dot: AppColors.highDot,
      bg: AppColors.highBg,
      border: AppColors.highBorder,
    );
  }
}

/// Pill badge displaying both a color dot and an explicit range label so
/// clinical status is never conveyed by color alone.
class LevelBadge extends StatelessWidget {
  final String label;
  final bool isGood;
  final bool isWarning;
  final bool neutral;
  final bool compact;

  const LevelBadge({
    super.key,
    required this.label,
    this.isGood = false,
    this.isWarning = false,
    this.neutral = false,
    this.compact = false,
  });

  factory LevelBadge.forBp(int systolic, int diastolic, {bool compact = false}) {
    final level = classifyBloodPressure(systolic, diastolic);
    return LevelBadge(
      label: bpLevelLabel(level),
      isGood: level == BpLevel.normal,
      isWarning: level == BpLevel.elevated,
      compact: compact,
    );
  }

  factory LevelBadge.forSugar(
    double value, {
    bool fasting = true,
    bool compact = false,
  }) {
    final level = classifyBloodSugar(value, fasting: fasting);
    return LevelBadge(
      label: sugarLevelLabel(level),
      isGood: level == SugarLevel.normal,
      isWarning: level == SugarLevel.borderline,
      compact: compact,
    );
  }

  factory LevelBadge.neutral(String label, {bool compact = false}) {
    return LevelBadge(label: label, neutral: true, compact: compact);
  }

  @override
  Widget build(BuildContext context) {
    final colors = neutral
        ? const VitalStatusColors(
            fg: AppColors.textSecondary,
            dot: AppColors.outlineVariant,
            bg: AppColors.surfaceMetric,
            border: AppColors.border,
          )
        : VitalStatusColors.fromFlags(isGood: isGood, isWarning: isWarning);

    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: colors.dot,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: colors.fg,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: colors.dot,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: colors.fg,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Brand mark used in app bars across VitalKin screens.
class VitalKinBrandMark extends StatelessWidget {
  final bool showContainer;

  const VitalKinBrandMark({super.key, this.showContainer = true});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showContainer)
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primaryContainer.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.health_and_safety_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          )
        else
          const Icon(
            Icons.health_and_safety_rounded,
            color: AppColors.primary,
            size: 24,
          ),
        const SizedBox(width: 10),
        const Text(
          'VitalKin',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
            letterSpacing: -0.4,
          ),
        ),
      ],
    );
  }
}

/// Tactile press-scale micro-interaction wrapper.
class PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;

  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius,
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    final duration = reduce ? Duration.zero : AppMotion.micro;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => _setPressed(true),
      onTapUp: widget.onTap == null ? null : (_) => _setPressed(false),
      onTapCancel: widget.onTap == null ? null : () => _setPressed(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed && !reduce ? 0.975 : 1.0,
        duration: duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Circular avatar with optional Hero transition and active status dot.
class MemberAvatar extends StatelessWidget {
  final Member member;
  final double size;
  final bool showActiveDot;

  const MemberAvatar({
    super.key,
    required this.member,
    this.size = 48,
    this.showActiveDot = false,
  });

  @override
  Widget build(BuildContext context) {
    final initial = member.name.isNotEmpty ? member.name[0].toUpperCase() : '?';
    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryContainer.withValues(alpha: 0.65),
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primaryContainer,
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * 0.4,
          fontWeight: FontWeight.w700,
          color: AppColors.onPrimaryContainer,
        ),
      ),
    );

    final heroAvatar = Hero(
      tag: 'member-avatar-${member.id ?? member.name}',
      child: Material(type: MaterialType.transparency, child: avatar),
    );

    if (!showActiveDot) return heroAvatar;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        heroAvatar,
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.surfaceCard, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

/// Pill chip showing a member's family relation.
class RelationChip extends StatelessWidget {
  final String relation;

  const RelationChip({super.key, required this.relation});

  @override
  Widget build(BuildContext context) {
    final isSelf = relation.toLowerCase() == 'self';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: isSelf
            ? AppColors.primaryContainer
            : AppColors.secondaryContainer.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        relation,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: isSelf
              ? AppColors.onPrimaryContainer
              : AppColors.onSecondaryContainer,
        ),
      ),
    );
  }
}

/// Compact vital tile displayed inside a HomeScreen [MemberCard].
class VitalMetricTile extends StatelessWidget {
  final String label;
  final String valueText;
  final String unit;
  final Widget statusBadge;

  const VitalMetricTile({
    super.key,
    required this.label,
    required this.valueText,
    required this.unit,
    required this.statusBadge,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMetric,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              statusBadge,
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(valueText, style: AppTheme.numeralStyle(22)),
                const SizedBox(width: 4),
                Text(
                  unit,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Card summarising one family member on the home screen.
class MemberCard extends StatelessWidget {
  final Member member;
  final String? latestSummary;
  final Reading? bpReading;
  final Reading? sugarReading;
  final Reading? weightReading;
  final DateTime? lastLogged;
  final VoidCallback onTap;

  const MemberCard({
    super.key,
    required this.member,
    this.latestSummary,
    this.bpReading,
    this.sugarReading,
    this.weightReading,
    this.lastLogged,
    required this.onTap,
  });

  List<Widget> _buildMetricTiles() {
    final tiles = <Widget>[];
    if (bpReading != null) {
      final r = bpReading!;
      tiles.add(
        VitalMetricTile(
          label: 'BP',
          valueText: '${r.value1.toInt()}/${r.value2?.toInt() ?? 0}',
          unit: 'mmHg',
          statusBadge: LevelBadge.forBp(
            r.value1.toInt(),
            r.value2?.toInt() ?? 0,
            compact: true,
          ),
        ),
      );
    }
    if (sugarReading != null) {
      final r = sugarReading!;
      tiles.add(
        VitalMetricTile(
          label: 'Sugar',
          valueText: '${r.value1.toInt()}',
          unit: 'mg/dL',
          statusBadge: LevelBadge.forSugar(
            r.value1,
            fasting: (r.sugarType ?? 'fasting') == 'fasting',
            compact: true,
          ),
        ),
      );
    }
    if (weightReading != null && tiles.length < 2) {
      final r = weightReading!;
      tiles.add(
        VitalMetricTile(
          label: 'Weight',
          valueText: r.value1.toStringAsFixed(1),
          unit: 'kg',
          statusBadge: LevelBadge.neutral('Logged', compact: true),
        ),
      );
    }
    return tiles;
  }

  @override
  Widget build(BuildContext context) {
    final tiles = _buildMetricTiles();
    final subtitleText = lastLogged != null
        ? '${member.age} yrs • Logged ${formatFriendlyTimestamp(lastLogged!)}'
        : '${member.age} yrs • No readings yet';

    return PressableScale(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      MemberAvatar(member: member, size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    member.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                RelationChip(relation: member.relation),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              subtitleText,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceMetric,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textSecondary,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  if (tiles.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(child: tiles[0]),
                        if (tiles.length > 1) ...[
                          const SizedBox(width: 10),
                          Expanded(child: tiles[1]),
                        ],
                      ],
                    ),
                  ] else if (latestSummary != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMetric,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        latestSummary!,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMetric,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.add_circle_outline_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Tap to log first vital reading',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Animated 7-day trend sparkline matching the Stitch member detail design.
class VitalSparkline extends StatelessWidget {
  final List<double> values;
  final Color lineColor;
  final Color bandColor;

  const VitalSparkline({
    super.key,
    required this.values,
    this.lineColor = AppColors.primary,
    this.bandColor = AppColors.primaryContainer,
  });

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduce ? 1.0 : 0.0, end: 1.0),
      duration: AppMotion.effective(context, AppMotion.chartDraw),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return CustomPaint(
          size: const Size(124, 46),
          painter: _SparklinePainter(
            values: values,
            lineColor: lineColor,
            bandColor: bandColor,
            progress: progress,
          ),
        );
      },
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;
  final Color bandColor;
  final double progress;

  _SparklinePainter({
    required this.values,
    required this.lineColor,
    required this.bandColor,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bandRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, size.height * 0.22, size.width, size.height * 0.56),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      bandRect,
      Paint()..color = bandColor.withValues(alpha: 0.35),
    );

    if (values.isEmpty) {
      final y = size.height * 0.5;
      canvas.drawLine(
        Offset(8, y),
        Offset(size.width - 8, y),
        Paint()
          ..color = AppColors.outlineVariant.withValues(alpha: 0.55)
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );
      return;
    }

    final pts = <Offset>[];
    if (values.length == 1) {
      pts.add(Offset(8, size.height * 0.5));
      pts.add(Offset(size.width - 8, size.height * 0.5));
    } else {
      final minV = values.reduce(math.min);
      final maxV = values.reduce(math.max);
      final span = (maxV - minV).abs();
      const padX = 6.0;
      const padY = 9.0;
      final usableW = size.width - padX * 2;
      final usableH = size.height - padY * 2;

      for (var i = 0; i < values.length; i++) {
        final x = padX + usableW * (i / (values.length - 1));
        final norm = span < 0.001 ? 0.5 : (values[i] - minV) / span;
        final y = padY + usableH * (1 - norm);
        pts.add(Offset(x, y));
      }
    }

    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }

    final metric = path.computeMetrics().first;
    final visible = metric.extractPath(0, metric.length * progress.clamp(0, 1));
    canvas.drawPath(
      visible,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    if (progress > 0.85) {
      final endPt = pts.last;
      final dotAlpha = ((progress - 0.85) / 0.15).clamp(0.0, 1.0);
      canvas.drawCircle(
        endPt,
        4.2,
        Paint()..color = Colors.white.withValues(alpha: dotAlpha),
      );
      canvas.drawCircle(
        endPt,
        3.0,
        Paint()..color = lineColor.withValues(alpha: dotAlpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.values != values ||
      oldDelegate.lineColor != lineColor;
}

/// Skeleton loading placeholder cards for the HomeScreen.
/// Loops only when [AppMotion.enableLoops] is true and reduced-motion is off.
class SkeletonMemberList extends StatefulWidget {
  final int count;

  const SkeletonMemberList({super.key, this.count = 3});

  @override
  State<SkeletonMemberList> createState() => _SkeletonMemberListState();
}

class _SkeletonMemberListState extends State<SkeletonMemberList>
    with SingleTickerProviderStateMixin {
  AnimationController? _ctrl;

  @override
  void initState() {
    super.initState();
    if (AppMotion.enableLoops) {
      _ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1100),
      )..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context) || _ctrl == null;
    if (reduce) {
      return _buildList(0.45);
    }
    return AnimatedBuilder(
      animation: _ctrl!,
      builder: (context, _) => _buildList(0.35 + (_ctrl!.value * 0.4)),
    );
  }

  Widget _buildList(double alpha) {
    final shimmerColor = AppColors.surfaceContainerHigh.withValues(alpha: alpha);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: widget.count,
      itemBuilder: (context, _) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: shimmerColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 130,
                        height: 15,
                        decoration: BoxDecoration(
                          color: shimmerColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 90,
                        height: 11,
                        decoration: BoxDecoration(
                          color: shimmerColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 66,
                    decoration: BoxDecoration(
                      color: shimmerColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    height: 66,
                    decoration: BoxDecoration(
                      color: shimmerColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Clinical non-diagnostic footer disclaimer.
class VitalKinDisclaimer extends StatelessWidget {
  const VitalKinDisclaimer({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Text(
        'VitalKin is a personal health log, not a medical device or diagnosis tool.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11.5,
          color: AppColors.textSecondary,
          height: 1.35,
        ),
      ),
    );
  }
}

/// Human-friendly clinical timestamp formatting (e.g. "Today, 8:30 AM").
String formatFriendlyTimestamp(DateTime dt, {DateTime? now}) {
  final ref = now ?? DateTime.now();
  final today = DateTime(ref.year, ref.month, ref.day);
  final target = DateTime(dt.year, dt.month, dt.day);
  final diffDays = today.difference(target).inDays;

  final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  final period = dt.hour >= 12 ? 'PM' : 'AM';
  final timePart = '$hour12:$minute $period';

  if (diffDays == 0) return 'Today, $timePart';
  if (diffDays == 1) return 'Yesterday, $timePart';
  return '${dt.day}/${dt.month}/${dt.year}, $timePart';
}
