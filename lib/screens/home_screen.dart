import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../db/app_database.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'member_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Member> _members = [];
  final Map<int, Reading?> _latestBp = {};
  final Map<int, Reading?> _latestSugar = {};
  final Map<int, Reading?> _latestWeight = {};
  final Map<int, DateTime?> _lastLogged = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final members = await AppDatabase.instance.getMembers();
    final bpMap = <int, Reading?>{};
    final sugarMap = <int, Reading?>{};
    final weightMap = <int, Reading?>{};
    final lastMap = <int, DateTime?>{};

    for (final m in members) {
      final id = m.id!;
      final bp = await AppDatabase.instance.latestReading(id, 'bp');
      final sugar = await AppDatabase.instance.latestReading(id, 'sugar');
      final weight = await AppDatabase.instance.latestReading(id, 'weight');
      bpMap[id] = bp;
      sugarMap[id] = sugar;
      weightMap[id] = weight;

      final timestamps = [bp?.timestamp, sugar?.timestamp, weight?.timestamp]
          .whereType<DateTime>()
          .toList()
        ..sort((a, b) => b.compareTo(a));
      lastMap[id] = timestamps.isEmpty ? null : timestamps.first;
    }

    if (!mounted) return;
    setState(() {
      _members = members;
      _latestBp
        ..clear()
        ..addAll(bpMap);
      _latestSugar
        ..clear()
        ..addAll(sugarMap);
      _latestWeight
        ..clear()
        ..addAll(weightMap);
      _lastLogged
        ..clear()
        ..addAll(lastMap);
      _loading = false;
    });
  }

  Future<void> _showAddMember() async {
    final nameCtrl = TextEditingController();
    final ageCtrl = TextEditingController();
    final heightCtrl = TextEditingController();
    String relation = 'Parent';
    String? errorMsg;
    const relations = [
      'Self',
      'Parent',
      'Grandparent',
      'Spouse',
      'Sibling',
      'Child',
      'Other',
    ];

    final addedName = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Theme(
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
                      const Text(
                        'Add family member',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Profiles stay stored privately on this device.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Name',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        textCapitalization: TextCapitalization.words,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: ageCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Age',
                                prefixIcon: Icon(Icons.cake_rounded),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: relation,
                              decoration: const InputDecoration(
                                labelText: 'Relation',
                              ),
                              items: relations
                                  .map(
                                    (r) => DropdownMenuItem(
                                      value: r,
                                      child: Text(r),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) => relation = v ?? relation,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: heightCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Height (cm, optional)',
                          prefixIcon: Icon(Icons.height_rounded),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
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
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: AppColors.highFg,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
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
                                final name = nameCtrl.text.trim();
                                final age = int.tryParse(ageCtrl.text.trim());
                                if (name.isEmpty ||
                                    age == null ||
                                    age <= 0 ||
                                    age > 120) {
                                  setSheetState(() {
                                    errorMsg =
                                        'Enter a name and a valid age (1–120).';
                                  });
                                  return;
                                }
                                await AppDatabase.instance.insertMember(
                                  Member(
                                    name: name,
                                    age: age,
                                    relation: relation,
                                    heightCm: double.tryParse(
                                      heightCtrl.text.trim(),
                                    ),
                                  ),
                                );
                                if (ctx.mounted) Navigator.pop(ctx, name);
                              },
                              icon: const Icon(Icons.person_add_rounded),
                              label: const Text('Add member'),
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
        );
      },
    );

    if (addedName != null && mounted) {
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
              Text('Added $addedName to your family log'),
            ],
          ),
        ),
      );
    }
  }

  Future<void> _openMember(Member member) async {
    await Navigator.push(
      context,
      AppMotion.route(MemberDetailScreen(member: member)),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    return Theme(
      data: AppTheme.light(),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          title: const VitalKinBrandMark(showContainer: false),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: PressableScale(
                onTap: _showAddMember,
                child: TextButton.icon(
                  onPressed: _showAddMember,
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.secondaryContainer,
                    foregroundColor: AppColors.onSecondaryContainer,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(
                    'Add Member',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: AnimatedSwitcher(
          duration: AppMotion.effective(context, AppMotion.transition),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _loading
              ? const SkeletonMemberList(key: ValueKey('loading'))
              : _members.isEmpty
                  ? _buildEmptyState(reduce)
                  : _buildMemberList(reduce),
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool reduce) {
    final content = Center(
      key: const ValueKey('empty'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.5),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primaryContainer,
                  width: 2,
                ),
              ),
              child: const Icon(
                Icons.family_restroom_rounded,
                size: 46,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'No family members yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Add the first person whose blood pressure, blood sugar, or weight you want to track.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.5,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 24),
            PressableScale(
              onTap: _showAddMember,
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _showAddMember,
                  icon: const Icon(Icons.person_add_rounded),
                  label: const Text('Add Family Member'),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const VitalKinDisclaimer(),
          ],
        ),
      ),
    );

    if (reduce) return content;
    return content
        .animate()
        .fadeIn(duration: AppMotion.transition, curve: Curves.easeOutCubic)
        .slideY(begin: 0.04, end: 0, duration: AppMotion.transition);
  }

  Widget _buildMemberList(bool reduce) {
    final countLabel =
        '${_members.length} ${_members.length == 1 ? 'member' : 'members'} tracked • All recent readings';

    return RefreshIndicator(
      key: const ValueKey('list'),
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 8, bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Family Vitals',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  countLabel,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < _members.length; i++)
            _buildAnimatedMemberCard(_members[i], i, reduce),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: PressableScale(
              onTap: _showAddMember,
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _showAddMember,
                  icon: const Icon(Icons.person_add_rounded),
                  label: const Text('Add Family Member'),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          const VitalKinDisclaimer(),
        ],
      ),
    );
  }

  Widget _buildAnimatedMemberCard(Member m, int index, bool reduce) {
    final id = m.id!;
    final card = MemberCard(
      member: m,
      bpReading: _latestBp[id],
      sugarReading: _latestSugar[id],
      weightReading: _latestWeight[id],
      lastLogged: _lastLogged[id],
      onTap: () => _openMember(m),
    );

    if (reduce) return card;
    final delay = AppMotion.staggerStep * index.clamp(0, 6);
    return card
        .animate()
        .fadeIn(
          delay: delay,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        )
        .slideY(
          begin: 0.06,
          end: 0,
          delay: delay,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
  }
}
