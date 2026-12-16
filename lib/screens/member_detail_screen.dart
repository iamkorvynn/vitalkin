import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../db/app_database.dart';
import '../health_logic.dart';
import '../models.dart';
import '../services/notification_service.dart';
import '../services/report_service.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class MemberDetailScreen extends StatefulWidget {
  final Member member;

  const MemberDetailScreen({super.key, required this.member});

  @override
  State<MemberDetailScreen> createState() => _MemberDetailScreenState();
}

class _MemberDetailScreenState extends State<MemberDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  List<Reading> _readings = [];
  List<Medicine> _medicines = [];
  String _chartMetric = 'bp';
  bool _showAllHistory = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _tabs.addListener(() {
      if (mounted) setState(() {});
    });
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final readings =
        await AppDatabase.instance.getReadings(widget.member.id!);
    final medicines =
        await AppDatabase.instance.getMedicines(widget.member.id!);
    if (!mounted) return;
    setState(() {
      _readings = readings;
      _medicines = medicines;
    });
  }

  Reading? _latestFor(String type) {
    for (final r in _readings) {
      if (r.type == type) return r;
    }
    return null;
  }

  List<double> _sparklineValues(String type) {
    final matches = _readings
        .where((r) => r.type == type)
        .take(7)
        .toList()
        .reversed
        .map((r) => r.value1)
        .toList();
    return matches;
  }

  // ---------- log reading bottom sheet ----------
  Future<void> _showAddReading(String initialType) async {
    String type = initialType;
    final v1Ctrl = TextEditingController();
    final v2Ctrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String sugarType = 'fasting';
    DateTime when = DateTime.now();
    String? errorMsg;

    final savedType = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Theme(
        data: AppTheme.light(),
        child: StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.outlineVariant.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      type == 'bp'
                          ? 'Log blood pressure'
                          : type == 'sugar'
                              ? 'Log blood sugar'
                              : 'Log weight',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'bp',
                          icon: Icon(Icons.favorite_rounded, size: 17),
                          label: Text('BP'),
                        ),
                        ButtonSegment(
                          value: 'sugar',
                          icon: Icon(Icons.water_drop_rounded, size: 17),
                          label: Text('Sugar'),
                        ),
                        ButtonSegment(
                          value: 'weight',
                          icon: Icon(Icons.monitor_weight_rounded, size: 17),
                          label: Text('Weight'),
                        ),
                      ],
                      selected: {type},
                      onSelectionChanged: (sel) {
                        setSheetState(() {
                          type = sel.first;
                          errorMsg = null;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    if (type == 'bp') ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: v1Ctrl,
                              decoration: const InputDecoration(
                                labelText: 'Systolic (mmHg)',
                                hintText: '120',
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: v2Ctrl,
                              decoration: const InputDecoration(
                                labelText: 'Diastolic (mmHg)',
                                hintText: '80',
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                    ] else if (type == 'sugar') ...[
                      TextField(
                        controller: v1Ctrl,
                        decoration: const InputDecoration(
                          labelText: 'Blood sugar (mg/dL)',
                          hintText: '98',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: sugarType,
                        decoration: const InputDecoration(labelText: 'Timing'),
                        items: const [
                          DropdownMenuItem(
                            value: 'fasting',
                            child: Text('Fasting'),
                          ),
                          DropdownMenuItem(
                            value: 'post-meal',
                            child: Text('Post-meal'),
                          ),
                        ],
                        onChanged: (v) => setSheetState(
                          () => sugarType = v ?? 'fasting',
                        ),
                      ),
                    ] else ...[
                      TextField(
                        controller: v1Ctrl,
                        decoration: const InputDecoration(
                          labelText: 'Weight (kg)',
                          hintText: '64.5',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Note (optional)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final date = await showDatePicker(
                          context: ctx,
                          initialDate: when,
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now(),
                        );
                        if (date == null || !ctx.mounted) return;
                        final time = await showTimePicker(
                          context: ctx,
                          initialTime: TimeOfDay.fromDateTime(when),
                        );
                        if (time == null) return;
                        setSheetState(() {
                          when = DateTime(
                            date.year,
                            date.month,
                            date.day,
                            time.hour,
                            time.minute,
                          );
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMetric,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              formatFriendlyTimestamp(when),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const Spacer(),
                            const Text(
                              'Change',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (errorMsg != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.highBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.highBorder),
                        ),
                        child: Text(
                          errorMsg!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.highFg,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            onPressed: () async {
                              final v1 = double.tryParse(v1Ctrl.text.trim());
                              if (v1 == null || v1 <= 0) {
                                setSheetState(() {
                                  errorMsg = 'Enter a valid reading value.';
                                });
                                return;
                              }
                              double? v2;
                              if (type == 'bp') {
                                v2 = double.tryParse(v2Ctrl.text.trim());
                                if (v2 == null || v2 <= 0 || v2 >= v1) {
                                  setSheetState(() {
                                    errorMsg =
                                        'Enter a valid diastolic value (below systolic).';
                                  });
                                  return;
                                }
                              }
                              await AppDatabase.instance.insertReading(
                                Reading(
                                  memberId: widget.member.id!,
                                  type: type,
                                  value1: v1,
                                  value2: v2,
                                  sugarType: type == 'sugar' ? sugarType : null,
                                  note: noteCtrl.text.trim().isEmpty
                                      ? null
                                      : noteCtrl.text.trim(),
                                  timestamp: when,
                                ),
                              );
                              if (ctx.mounted) Navigator.pop(ctx, type);
                            },
                            icon: const Icon(Icons.check_rounded),
                            label: const Text('Save reading'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );

    if (savedType != null && mounted) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primaryContainer,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Saved ${_readingTitleForType(savedType).toLowerCase()} reading',
              ),
            ],
          ),
        ),
      );
    }
  }

  // ---------- add medicine bottom sheet ----------
  Future<void> _showAddMedicine() async {
    final nameCtrl = TextEditingController();
    final doseCtrl = TextEditingController();
    int timesPerDay = 1;
    List<String> times = defaultReminderTimes(1);
    String? errorMsg;

    Future<void> pickTime(
      BuildContext ctx,
      int index,
      StateSetter setSheetState,
    ) async {
      final current = parseTimeOfDay(times[index]);
      final picked = await showTimePicker(
        context: ctx,
        initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      );
      if (picked != null) {
        setSheetState(() {
          times[index] = formatTimeOfDay(picked.hour, picked.minute);
        });
      }
    }

    final savedName = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Theme(
        data: AppTheme.light(),
        child: StatefulBuilder(
          builder: (ctx, setSheetState) => Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.outlineVariant.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Add medicine',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Medicine name',
                      prefixIcon: Icon(Icons.medication_rounded),
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: doseCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Dose (e.g. 500 mg, 1 tablet)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: timesPerDay,
                    decoration:
                        const InputDecoration(labelText: 'Times per day'),
                    items: [1, 2, 3, 4]
                        .map(
                          (n) => DropdownMenuItem(value: n, child: Text('$n')),
                        )
                        .toList(),
                    onChanged: (v) => setSheetState(() {
                      timesPerDay = v ?? 1;
                      times = defaultReminderTimes(timesPerDay);
                    }),
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(times.length, (i) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => pickTime(ctx, i, setSheetState),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMetric,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.alarm_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Dose ${i + 1} — ${times[i]}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const Spacer(),
                              const Icon(
                                Icons.edit_rounded,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const Text(
                    'A daily reminder is scheduled on this device for each time above.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.highBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.highBorder),
                      ),
                      child: Text(
                        errorMsg!,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.highFg,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: () async {
                            final name = nameCtrl.text.trim();
                            final dose = doseCtrl.text.trim();
                            if (name.isEmpty || dose.isEmpty) {
                              setSheetState(() {
                                errorMsg =
                                    'Enter the medicine name and dose.';
                              });
                              return;
                            }
                            final id = await AppDatabase.instance.insertMedicine(
                              Medicine(
                                memberId: widget.member.id!,
                                name: name,
                                dose: dose,
                                times: times,
                              ),
                            );
                            await NotificationService.instance
                                .scheduleMedicineReminders(
                              Medicine(
                                id: id,
                                memberId: widget.member.id!,
                                name: name,
                                dose: dose,
                                times: times,
                              ),
                            );
                            if (ctx.mounted) Navigator.pop(ctx, name);
                          },
                          icon: const Icon(Icons.check_rounded),
                          label: const Text('Save medicine'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (savedName != null && mounted) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Scheduled reminders for $savedName')),
      );
    }
  }

  Future<void> _deleteMedicine(Medicine med) async {
    await NotificationService.instance.cancelMedicineReminders(med);
    await AppDatabase.instance.deleteMedicine(med.id!);
    _load();
  }

  Future<void> _deleteMember() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Theme(
        data: AppTheme.light(),
        child: AlertDialog(
          title: const Text('Remove member?'),
          content: Text(
            'This deletes ${widget.member.name} and all their readings and medicines. This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.highFg),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      for (final med in _medicines) {
        await NotificationService.instance.cancelMedicineReminders(med);
      }
      await AppDatabase.instance.deleteMember(widget.member.id!);
      if (mounted) Navigator.pop(context);
    }
  }

  Widget _badgeFor(Reading r, {bool compact = false}) {
    if (r.type == 'bp') {
      return LevelBadge.forBp(
        r.value1.toInt(),
        r.value2?.toInt() ?? 0,
        compact: compact,
      );
    }
    if (r.type == 'sugar') {
      return LevelBadge.forSugar(
        r.value1,
        fasting: (r.sugarType ?? 'fasting') == 'fasting',
        compact: compact,
      );
    }
    return LevelBadge.neutral('Logged', compact: compact);
  }

  Color _dotColorFor(Reading r) {
    if (r.type == 'bp') {
      final level =
          classifyBloodPressure(r.value1.toInt(), r.value2?.toInt() ?? 0);
      return switch (level) {
        BpLevel.normal => AppColors.normalDot,
        BpLevel.elevated => AppColors.watchDot,
        BpLevel.high => AppColors.highDot,
      };
    }
    if (r.type == 'sugar') {
      final level = classifyBloodSugar(
        r.value1,
        fasting: (r.sugarType ?? 'fasting') == 'fasting',
      );
      return switch (level) {
        SugarLevel.normal => AppColors.normalDot,
        SugarLevel.borderline => AppColors.watchDot,
        SugarLevel.high => AppColors.highDot,
      };
    }
    return AppColors.primary;
  }

  String _statusWordFor(Reading r) {
    if (r.type == 'bp') {
      return bpLevelLabel(
        classifyBloodPressure(r.value1.toInt(), r.value2?.toInt() ?? 0),
      );
    }
    if (r.type == 'sugar') {
      return sugarLevelLabel(
        classifyBloodSugar(
          r.value1,
          fasting: (r.sugarType ?? 'fasting') == 'fasting',
        ),
      );
    }
    return 'Logged';
  }

  String _readingTitleForType(String type) {
    switch (type) {
      case 'bp':
        return 'Blood Pressure';
      case 'sugar':
        return 'Blood Sugar';
      case 'weight':
        return 'Weight';
      default:
        return type;
    }
  }

  Widget _overallVitalsStatus() {
    final bp = _latestFor('bp');
    final sugar = _latestFor('sugar');
    if (_readings.isEmpty) {
      return LevelBadge.neutral('No readings');
    }
    var hasHigh = false;
    var hasWatch = false;
    if (bp != null) {
      final lvl =
          classifyBloodPressure(bp.value1.toInt(), bp.value2?.toInt() ?? 0);
      if (lvl == BpLevel.high) hasHigh = true;
      if (lvl == BpLevel.elevated) hasWatch = true;
    }
    if (sugar != null) {
      final lvl = classifyBloodSugar(
        sugar.value1,
        fasting: (sugar.sugarType ?? 'fasting') == 'fasting',
      );
      if (lvl == SugarLevel.high) hasHigh = true;
      if (lvl == SugarLevel.borderline) hasWatch = true;
    }
    if (hasHigh) {
      return const LevelBadge(label: 'Attention needed');
    }
    if (hasWatch) {
      return const LevelBadge(label: 'Watch range', isWarning: true);
    }
    return const LevelBadge(label: 'All in range', isGood: true);
  }

  // ---------- overview / readings tab ----------
  Widget _buildReadingsTab(bool reduce) {
    final bp = _latestFor('bp');
    final sugar = _latestFor('sugar');
    final weight = _latestFor('weight');
    final historyItems =
        _showAllHistory ? _readings : _readings.take(6).toList();

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Latest Vitals',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                _overallVitalsStatus(),
              ],
            ),
            const SizedBox(height: 12),

            _buildVitalSummaryCard(
              index: 0,
              reduce: reduce,
              type: 'bp',
              title: 'Blood Pressure (BP)',
              icon: Icons.favorite_rounded,
              reading: bp,
              primaryNumber: bp != null
                  ? '${bp.value1.toInt()}/${bp.value2?.toInt() ?? 0}'
                  : '—',
              unit: 'mmHg',
              badge: bp != null
                  ? _badgeFor(bp)
                  : LevelBadge.neutral('No data'),
              sparkColor: bp != null ? _dotColorFor(bp) : AppColors.primary,
              sparkValues: _sparklineValues('bp'),
            ),
            const SizedBox(height: 10),

            _buildVitalSummaryCard(
              index: 1,
              reduce: reduce,
              type: 'sugar',
              title: 'Blood Sugar',
              icon: Icons.water_drop_rounded,
              reading: sugar,
              primaryNumber: sugar != null ? '${sugar.value1.toInt()}' : '—',
              unit: 'mg/dL',
              subtitleOverride: sugar != null
                  ? '${sugar.sugarType == 'post-meal' ? 'Post-meal' : 'Fasting'} • 7-day trend'
                  : '7-day trend',
              badge: sugar != null
                  ? _badgeFor(sugar)
                  : LevelBadge.neutral('No data'),
              sparkColor:
                  sugar != null ? _dotColorFor(sugar) : AppColors.primary,
              sparkValues: _sparklineValues('sugar'),
            ),
            const SizedBox(height: 10),

            _buildVitalSummaryCard(
              index: 2,
              reduce: reduce,
              type: 'weight',
              title: 'Weight',
              icon: Icons.monitor_weight_rounded,
              reading: weight,
              primaryNumber:
                  weight != null ? weight.value1.toStringAsFixed(1) : '—',
              unit: 'kg',
              subtitleOverride: _weightSubtitle(weight),
              badge: weight != null
                  ? LevelBadge.neutral('Logged')
                  : LevelBadge.neutral('No data'),
              sparkColor: AppColors.primary,
              sparkValues: _sparklineValues('weight'),
            ),

            const SizedBox(height: 22),

            // Recent History header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent History',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                if (_readings.length > 6)
                  TextButton(
                    onPressed: () =>
                        setState(() => _showAllHistory = !_showAllHistory),
                    child: Text(
                      _showAllHistory
                          ? 'Show recent'
                          : 'View all (${_readings.length})',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            if (_readings.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'No readings yet.\nTap "Log reading" below to record the first vital.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < historyItems.length; i++) ...[
                      if (i > 0) const Divider(),
                      _buildHistoryRow(historyItems[i]),
                    ],
                  ],
                ),
              ),
          ],
        ),

        // Sticky bottom CTA matching Stitch member detail
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.surface.withValues(alpha: 0.0),
                  AppColors.surface.withValues(alpha: 0.94),
                  AppColors.surface,
                ],
              ),
            ),
            child: PressableScale(
              onTap: () => _showAddReading('bp'),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _showAddReading('bp'),
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  label: const Text('Log reading'),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _weightSubtitle(Reading? weight) {
    if (weight == null) return '7-day trend';
    final bmi = widget.member.bmi(weight.value1);
    if (bmi == null) return '7-day trend';
    return 'BMI ${bmi.toStringAsFixed(1)} • 7-day trend';
  }

  Widget _buildVitalSummaryCard({
    required int index,
    required bool reduce,
    required String type,
    required String title,
    required IconData icon,
    required Reading? reading,
    required String primaryNumber,
    required String unit,
    String? subtitleOverride,
    required Widget badge,
    required Color sparkColor,
    required List<double> sparkValues,
  }) {
    final card = PressableScale(
      onTap: () => _showAddReading(type),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.025),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitleOverride ?? '7-day trend',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                badge,
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(primaryNumber, style: AppTheme.numeralStyle(30)),
                        if (reading != null) ...[
                          const SizedBox(width: 5),
                          Text(
                            unit,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                VitalSparkline(
                  values: sparkValues,
                  lineColor: sparkColor,
                  bandColor: sparkColor.withValues(alpha: 0.25),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (reduce) return card;
    final delay = AppMotion.staggerStep * index;
    return card
        .animate()
        .fadeIn(
          delay: delay,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        )
        .slideY(
          begin: 0.05,
          end: 0,
          delay: delay,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
  }

  Widget _buildHistoryRow(Reading r) {
    final dotColor = _dotColorFor(r);
    final statusWord = _statusWordFor(r);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _readingTitleForType(r.type),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatFriendlyTimestamp(r.timestamp),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (r.note != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    r.note!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                r.displayValue,
                style: AppTheme.numeralStyle(14),
              ),
              const SizedBox(height: 2),
              Text(
                statusWord,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: dotColor,
                ),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Delete reading',
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 19,
              color: AppColors.textSecondary,
            ),
            onPressed: () async {
              await AppDatabase.instance.deleteReading(r.id!);
              _load();
            },
          ),
        ],
      ),
    );
  }

  // ---------- charts tab ----------
  Widget _buildChartTab(BuildContext context) {
    final data = _readings
        .where((r) => r.type == _chartMetric)
        .take(14)
        .toList()
        .reversed
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Blood pressure'),
                selected: _chartMetric == 'bp',
                onSelected: (_) => setState(() => _chartMetric = 'bp'),
              ),
              ChoiceChip(
                label: const Text('Blood sugar'),
                selected: _chartMetric == 'sugar',
                onSelected: (_) => setState(() => _chartMetric = 'sugar'),
              ),
              ChoiceChip(
                label: const Text('Weight'),
                selected: _chartMetric == 'weight',
                onSelected: (_) => setState(() => _chartMetric = 'weight'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: AppMotion.effective(context, AppMotion.transition),
            switchInCurve: Curves.easeOutCubic,
            child: data.isEmpty
                ? Container(
                    key: ValueKey('empty-$_chartMetric'),
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Text(
                      'No readings for this metric yet.\nLog one to see the trend chart.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  )
                : _buildChartCard(context, data),
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard(BuildContext context, List<Reading> data) {
    final spots = <FlSpot>[];
    final spots2 = <FlSpot>[];
    for (var i = 0; i < data.length; i++) {
      spots.add(FlSpot(i.toDouble(), data[i].value1));
      if (_chartMetric == 'bp' && data[i].value2 != null) {
        spots2.add(FlSpot(i.toDouble(), data[i].value2!));
      }
    }
    final allValues = [
      ...spots.map((s) => s.y),
      ...spots2.map((s) => s.y),
    ];
    var minY = allValues.reduce((a, b) => a < b ? a : b);
    var maxY = allValues.reduce((a, b) => a > b ? a : b);
    final pad = (maxY - minY) * 0.2 + 5;
    minY -= pad;
    maxY += pad;

    List<HorizontalLine> refLines() {
      if (_chartMetric == 'bp') {
        return [
          HorizontalLine(
            y: 120,
            color: AppColors.normalDot.withValues(alpha: 0.6),
            strokeWidth: 1.2,
            dashArray: [5, 5],
          ),
          HorizontalLine(
            y: 80,
            color: AppColors.normalDot.withValues(alpha: 0.6),
            strokeWidth: 1.2,
            dashArray: [5, 5],
          ),
        ];
      }
      if (_chartMetric == 'sugar') {
        final fasting = data.any((r) => r.sugarType == 'fasting');
        return fasting
            ? [
                HorizontalLine(
                  y: 70,
                  color: AppColors.normalDot.withValues(alpha: 0.6),
                  strokeWidth: 1.2,
                  dashArray: [5, 5],
                ),
                HorizontalLine(
                  y: 100,
                  color: AppColors.normalDot.withValues(alpha: 0.6),
                  strokeWidth: 1.2,
                  dashArray: [5, 5],
                ),
              ]
            : [
                HorizontalLine(
                  y: 140,
                  color: AppColors.normalDot.withValues(alpha: 0.6),
                  strokeWidth: 1.2,
                  dashArray: [5, 5],
                ),
              ];
      }
      return [];
    }

    final bars = <LineChartBarData>[
      LineChartBarData(
        spots: spots,
        isCurved: true,
        color: AppColors.primary,
        barWidth: 3,
        dotData: const FlDotData(show: true),
        belowBarData: BarAreaData(
          show: true,
          color: AppColors.primaryContainer.withValues(alpha: 0.3),
        ),
      ),
    ];
    if (spots2.isNotEmpty) {
      bars.add(
        LineChartBarData(
          spots: spots2,
          isCurved: true,
          color: AppColors.watchDot,
          barWidth: 2.8,
          dotData: const FlDotData(show: true),
        ),
      );
    }

    return Container(
      key: ValueKey('chart-$_chartMetric-${data.length}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _chartMetric == 'bp'
                ? 'Teal: systolic • Amber: diastolic • Dashed: healthy 120 / 80'
                : _chartMetric == 'sugar'
                    ? 'Dashed: healthy range (fasting 70–100, post-meal under 140)'
                    : 'Last 14 weight readings (kg)',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 250,
            child: LineChart(
              LineChartData(
                minY: minY,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: AppColors.surfaceContainer,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: const Border(
                    left: BorderSide(color: AppColors.border),
                    bottom: BorderSide(color: AppColors.border),
                  ),
                ),
                extraLinesData: ExtraLinesData(horizontalLines: refLines()),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= data.length) {
                          return const SizedBox.shrink();
                        }
                        final d = data[i].timestamp;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '${d.day}/${d.month}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                lineBarsData: bars,
              ),
              duration: AppMotion.effective(context, AppMotion.chartDraw),
              curve: Curves.easeOutCubic,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- medicines tab ----------
  Widget _buildMedicinesTab(bool reduce) {
    return Column(
      children: [
        Expanded(
          child: _medicines.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer
                                .withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.medication_rounded,
                            size: 34,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No medicines yet',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Add a daily medicine to set up calm on-device reminders.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  itemCount: _medicines.length,
                  itemBuilder: (context, i) {
                    final med = _medicines[i];
                    final card = Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer
                                  .withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.medication_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${med.name} — ${med.dose}',
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: med.times
                                      .map(
                                        (t) => Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.surfaceMetric,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.alarm_rounded,
                                                size: 12,
                                                color: AppColors.primary,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                t,
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete medicine',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.textSecondary,
                            ),
                            onPressed: () => _deleteMedicine(med),
                          ),
                        ],
                      ),
                    );
                    if (reduce) return card;
                    return card
                        .animate()
                        .fadeIn(
                          delay: AppMotion.staggerStep * i.clamp(0, 6),
                          duration: const Duration(milliseconds: 240),
                        )
                        .slideY(begin: 0.05, end: 0);
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: PressableScale(
            onTap: _showAddMedicine,
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _showAddMedicine,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add medicine'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.member;
    final reduce = AppMotion.reduceMotion(context);
    final latestAny = _readings.isNotEmpty ? _readings.first.timestamp : null;

    return Theme(
      data: AppTheme.light(),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.pop(context),
          ),
          centerTitle: true,
          title: const VitalKinBrandMark(showContainer: false),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (value) async {
                if (value == 'pdf') {
                  await ReportService.instance.sharePdf(m);
                } else if (value == 'csv') {
                  await ReportService.instance.shareCsv(m);
                } else if (value == 'delete') {
                  _deleteMember();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'pdf',
                  child: Row(
                    children: [
                      Icon(Icons.picture_as_pdf_rounded, size: 19),
                      SizedBox(width: 10),
                      Text('Share PDF report for doctor'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'csv',
                  child: Row(
                    children: [
                      Icon(Icons.table_chart_rounded, size: 19),
                      SizedBox(width: 10),
                      Text('Share readings as CSV'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 19,
                        color: AppColors.highFg,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Remove member',
                        style: TextStyle(color: AppColors.highFg),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            // Profile Header Card matching Stitch member detail
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.025),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    MemberAvatar(
                      member: m,
                      size: 62,
                      showActiveDot: true,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  m.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              RelationChip(relation: m.relation),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            m.heightCm != null
                                ? '${m.age} yrs • ${m.heightCm!.toStringAsFixed(0)} cm'
                                : '${m.age} yrs',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.schedule_rounded,
                                size: 15,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  latestAny != null
                                      ? 'Last checked: ${formatFriendlyTimestamp(latestAny)}'
                                      : 'No readings logged yet',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Segmented Pill Tab Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TabBar(
                  controller: _tabs,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  indicator: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textSecondary,
                  labelStyle: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                  tabs: const [
                    Tab(height: 36, text: 'Readings'),
                    Tab(height: 36, text: 'Charts'),
                    Tab(height: 36, text: 'Medicines'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),

            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _buildReadingsTab(reduce),
                  _buildChartTab(context),
                  _buildMedicinesTab(reduce),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
