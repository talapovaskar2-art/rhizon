import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rhizon/app.dart';
import 'package:rhizon/core/store.dart';

void main() {
  testWidgets('Demo stays explicit and scanner never invents readings', (
    tester,
  ) async {
    final store = ResearchStore(configured: false);
    await tester.pumpWidget(RhizonApp(store: store));
    await tester.ensureVisible(find.text('Открыть Demo Mode'));
    await tester.tap(find.text('Открыть Demo Mode'));
    await tester.pumpAndSettle();
    expect(find.text('DEMO'), findsOneWidget);
    expect(find.textContaining('Измерений пока нет.'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.center_focus_strong).last);
    await tester.pumpAndSettle();
    expect(find.text('Ожидание кадра'), findsOneWidget);
    expect(find.textContaining('23.6'), findsNothing);
    store.dispose();
  });
}
