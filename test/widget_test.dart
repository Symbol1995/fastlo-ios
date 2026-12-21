import 'package:fasting/data/app_store.dart';
import 'package:fasting/main.dart';
import 'package:fasting/models/models.dart';
import 'package:fasting/services/ad_service.dart';
import 'package:fasting/services/purchase_service.dart';
import 'package:fasting/state/fastly_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<FastlyController> _controller({bool onboarded = false, bool pro = false}) async {
  SharedPreferences.setMockInitialValues({
    if (onboarded) 'onboarded': true,
    if (pro) 'proUnlocked': true,
  });
  final prefs = await SharedPreferences.getInstance();
  return FastlyController(
    store: AppStore(prefs),
    purchases: PurchaseService(),
    clock: () => DateTime(2026, 12, 21, 10),
  );
}

Future<void> _phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first launch shows skippable onboarding and never a paywall block', (tester) async {
    await _phone(tester);
    final controller = await _controller();
    await tester.pumpWidget(FastlyApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('What is your goal?'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Fastly Pro'), findsNothing);

    expect(find.byKey(AdService.bannerSlotKey), findsNothing);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Start Fast'), findsOneWidget);
    expect(controller.onboarded, isTrue);
    expect(find.byKey(AdService.bannerSlotKey), findsOneWidget);
  });

  testWidgets('timer starts and ends a fast, then saves history', (tester) async {
    await _phone(tester);
    final controller = await _controller(onboarded: true);
    await tester.pumpWidget(FastlyApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Start Fast'));
    await tester.tap(find.text('Start Fast'));
    await tester.pump();
    expect(controller.isFasting, isTrue);
    expect(find.text('End Fast'), findsOneWidget);

    await tester.ensureVisible(find.text('End Fast'));
    await tester.tap(find.text('End Fast'));
    await tester.pumpAndSettle();
    expect(find.text('Fast complete'), findsOneWidget);
    await tester.tap(find.text('Save fast'));
    await tester.pumpAndSettle();
    expect(controller.sessions, isNotEmpty);
    expect(controller.isFasting, isFalse);
  });

  testWidgets('locked Pro plan opens the paywall with restore and legal links', (tester) async {
    await _phone(tester);
    final controller = await _controller(onboarded: true);
    await tester.pumpWidget(FastlyApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Plans'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('18:6 Fat Burn'), 200);
    await tester.tap(find.text('18:6 Fat Burn'));
    await tester.pumpAndSettle();

    expect(find.text('Fastly Pro'), findsWidgets);
    expect(find.text('100% Ad-Free Experience'), findsOneWidget);
    expect(find.text('7-Day Free Trial'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Restore Purchases'), 200);
    expect(find.text('Restore Purchases'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Privacy Policy'), 200);
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Terms of Use (EULA)'), findsOneWidget);
    expect(find.textContaining('Auto-renews unless canceled'), findsOneWidget);
  });

  testWidgets('Arabic switches the shell into RTL', (tester) async {
    await _phone(tester);
    final controller = await _controller(onboarded: true);
    await controller.setLocale('ar');
    await tester.pumpWidget(FastlyApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('المؤقت'), findsWidgets);
    final direction = tester.widget<Directionality>(find.byType(Directionality).first);
    expect(direction.textDirection, TextDirection.rtl);
  });

  testWidgets('banner slot hides immediately when Fastly Pro is unlocked', (tester) async {
    await _phone(tester);
    final controller = await _controller(onboarded: true);
    await tester.pumpWidget(FastlyApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byKey(AdService.bannerSlotKey), findsOneWidget);

    await controller.unlockPro();
    await tester.pumpAndSettle();
    expect(controller.isPro, isTrue);
    expect(find.byKey(AdService.bannerSlotKey), findsNothing);
  });

  testWidgets('Pro subscribers never see the banner slot', (tester) async {
    await _phone(tester);
    final controller = await _controller(onboarded: true, pro: true);
    await tester.pumpWidget(FastlyApp(controller: controller));
    await tester.pumpAndSettle();

    expect(controller.isPro, isTrue);
    expect(find.byKey(AdService.bannerSlotKey), findsNothing);
  });

  test('controller gating refuses locked plans until Pro is unlocked', () async {
    final controller = await _controller(onboarded: true);
    final locked = await controller.selectPlan(const FastingPlan(id: 'warrior204', fastHours: 20, eatHours: 4, pro: true));
    expect(locked, isFalse);
    expect(controller.planId, 'lean168');
    await controller.unlockPro();
    final opened = await controller.selectPlan(const FastingPlan(id: 'warrior204', fastHours: 20, eatHours: 4, pro: true));
    expect(opened, isTrue);
    expect(controller.planId, 'warrior204');
  });
}
