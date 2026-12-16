import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:vitalkin/db/app_database.dart';
import 'package:vitalkin/models.dart';
import 'package:vitalkin/screens/home_screen.dart';
import 'package:vitalkin/screens/member_detail_screen.dart';
import 'package:vitalkin/screens/onboarding_screen.dart';
import 'package:vitalkin/theme/app_theme.dart';
import 'package:vitalkin/widgets/widgets.dart';

Future<void> pumpAsync(WidgetTester tester, {int ticks = 8}) async {
  for (var i = 0; i < ticks; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
}

void main() {
  late Directory tempDbDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    tempDbDir = Directory.systemTemp.createTempSync('vitalkin_widget_test_');
    await databaseFactory.setDatabasesPath(tempDbDir.path);
  });

  tearDownAll(() {
    if (tempDbDir.existsSync()) {
      tempDbDir.deleteSync(recursive: true);
    }
  });

  setUp(() {
    AppMotion.enableLoops = false;
  });

  tearDown(() {
    AppMotion.enableLoops = true;
  });

  testWidgets('onboarding shows the explainer pages and finishes',
      (tester) async {
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(onDone: () => done = true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your family\'s health, in one place'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
    expect(find.textContaining('not a medical device'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(done, isTrue);
  });

  testWidgets('onboarding Next advances through all 3 slides and Skip finishes',
      (tester) async {
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(onDone: () => done = true),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Log vitals in seconds'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Spot trends & never miss a dose'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(done, isTrue);
  });

  testWidgets('LevelBadge shows Normal for a healthy BP reading',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: LevelBadge.forBp(115, 75)),
      ),
    );
    expect(find.text('Normal'), findsOneWidget);
  });

  testWidgets('LevelBadge shows Elevated and Borderline watch states',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              LevelBadge.forBp(125, 75),
              LevelBadge.forSugar(112),
              LevelBadge.neutral('Logged'),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Elevated'), findsOneWidget);
    expect(find.text('Borderline'), findsOneWidget);
    expect(find.text('Logged'), findsOneWidget);
  });

  testWidgets('LevelBadge shows High for a high sugar reading',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: LevelBadge.forSugar(180)),
      ),
    );
    expect(find.text('High'), findsOneWidget);
  });

  testWidgets('MemberCard shows name, relation, age and latest summary',
      (tester) async {
    const member = Member(id: 1, name: 'Asha', age: 62, relation: 'Parent');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MemberCard(
            member: member,
            latestSummary: 'BP 120/80 mmHg',
            onTap: () {},
          ),
        ),
      ),
    );
    expect(find.text('Asha'), findsOneWidget);
    expect(find.textContaining('Parent'), findsOneWidget);
    expect(find.textContaining('BP 120/80'), findsOneWidget);
  });

  testWidgets('MemberCard renders structured BP and Sugar tiles and handles tap',
      (tester) async {
    var tapped = false;
    final now = DateTime.now();
    const member = Member(id: 1, name: 'Asha', age: 58, relation: 'Mother');
    final bp = Reading(
      memberId: 1,
      type: 'bp',
      value1: 118,
      value2: 78,
      timestamp: now,
    );
    final sugar = Reading(
      memberId: 1,
      type: 'sugar',
      value1: 98,
      sugarType: 'fasting',
      timestamp: now,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MemberCard(
            member: member,
            bpReading: bp,
            sugarReading: sugar,
            lastLogged: now,
            onTap: () => tapped = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('118/78'), findsOneWidget);
    expect(find.text('mmHg'), findsOneWidget);
    expect(find.text('98'), findsOneWidget);
    expect(find.text('mg/dL'), findsOneWidget);
    expect(find.text('Normal'), findsNWidgets(2));

    await tester.tap(find.text('Asha'));
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
  });

  testWidgets('VitalSparkline and SkeletonMemberList settle cleanly',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              VitalSparkline(values: [118, 120, 116, 122, 120]),
              Expanded(child: SkeletonMemberList(count: 2)),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(VitalSparkline), findsOneWidget);
    expect(find.byType(SkeletonMemberList), findsOneWidget);
  });

  testWidgets('HomeScreen starts empty with no seed data and clinical header',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('VitalKin'), findsOneWidget);
    expect(find.text('Add Member'), findsOneWidget);

    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.text('No family members yet'), findsOneWidget);
    expect(find.text('Add Family Member'), findsOneWidget);
  });

  testWidgets('HomeScreen shows saved members and opens MemberDetailScreen',
      (tester) async {
    late int memberId;
    await tester.runAsync(() async {
      memberId = await AppDatabase.instance.insertMember(
        const Member(name: 'Asha', age: 58, relation: 'Mother'),
      );
      await AppDatabase.instance.insertReading(
        Reading(
          memberId: memberId,
          type: 'bp',
          value1: 118,
          value2: 78,
          timestamp: DateTime.now(),
        ),
      );
      await AppDatabase.instance.insertReading(
        Reading(
          memberId: memberId,
          type: 'sugar',
          value1: 98,
          sugarType: 'fasting',
          timestamp: DateTime.now(),
        ),
      );
    });

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await pumpAsync(tester);
    await tester.pumpAndSettle();

    expect(find.text('Family Vitals'), findsOneWidget);
    expect(find.text('Asha'), findsOneWidget);
    expect(find.text('118/78'), findsOneWidget);
    expect(find.text('98'), findsOneWidget);

    await tester.tap(find.text('Asha'));
    await pumpAsync(tester);
    await tester.pumpAndSettle();

    expect(find.text('Latest Vitals'), findsOneWidget);
    expect(find.text('All in range'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -420));
    await tester.pumpAndSettle();
    expect(find.text('Recent History'), findsOneWidget);

    await tester.tap(find.text('Charts'));
    await tester.pumpAndSettle();
    expect(find.text('Blood pressure'), findsOneWidget);

    await tester.runAsync(() => AppDatabase.instance.deleteMember(memberId));
  });

  testWidgets(
      'MemberDetailScreen renders profile header, vitals cards, tabs and Log reading CTA',
      (tester) async {
    const member = Member(
      id: 7,
      name: 'Rajesh',
      age: 64,
      relation: 'Father',
      heightCm: 172,
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: MemberDetailScreen(member: member),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 250)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rajesh'), findsOneWidget);
    expect(find.text('Father'), findsOneWidget);
    expect(find.textContaining('64 yrs'), findsOneWidget);
    expect(find.text('Readings'), findsOneWidget);
    expect(find.text('Charts'), findsOneWidget);
    expect(find.text('Medicines'), findsOneWidget);
    expect(find.text('Blood Pressure (BP)'), findsOneWidget);
    expect(find.text('Blood Sugar'), findsOneWidget);
    expect(find.text('Weight'), findsOneWidget);
    expect(find.text('Log reading'), findsOneWidget);

    await tester.tap(find.text('Medicines'));
    await tester.pumpAndSettle();
    expect(find.text('No medicines yet'), findsOneWidget);
    expect(find.text('Add medicine'), findsOneWidget);
  });

  test('AppTheme uses clinical teal primary and Material 3', () {
    final theme = AppTheme.light();
    expect(theme.useMaterial3, isTrue);
    expect(theme.colorScheme.primary, AppColors.primary);
    expect(theme.scaffoldBackgroundColor, AppColors.surface);
  });
}
