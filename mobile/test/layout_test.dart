import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rhizon/app.dart';
import 'package:rhizon/core/store.dart';

void main() {
  for (final entry in {
    'phone': const Size(430, 932),
    'tablet': const Size(1024, 900),
    'desktop': const Size(1440, 1080),
  }.entries) {
    testWidgets('Layout ${entry.key} with explicit demo state', (tester) async {
      tester.view.physicalSize = entry.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = ResearchStore(configured: false)..enterDemo();
      await tester.pumpWidget(RhizonApp(store: store));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/${entry.key}.png'),
      );
      store.dispose();
    });
  }
  for (final registering in [false, true]) {
    testWidgets('Portal authentication ${registering ? 'signup' : 'signin'}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final store = ResearchStore(configured: false);
      await tester.pumpWidget(RhizonApp(store: store));
      if (registering) {
        await tester.tap(find.text('Создать аккаунт'));
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/${registering ? 'signup' : 'signin'}.png'),
      );
      store.dispose();
    });
  }
  testWidgets('Narrow signup supports enlarged text with keyboard insets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final store = ResearchStore(configured: false);
    await tester.pumpWidget(RhizonApp(store: store));
    await tester.tap(find.text('Создать аккаунт'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextField).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/signup-mobile-keyboard.png'),
    );
    store.dispose();
  });
  testWidgets('Scanner supports enlarged text on narrow phone', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = ResearchStore(configured: false)..enterDemo();
    await tester.pumpWidget(RhizonApp(store: store));
    await tester.tap(find.byIcon(Icons.center_focus_strong).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/scanner-large-text.png'),
    );
    store.dispose();
  });
}
