import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mochi_cat_drop/app.dart';
import 'package:mochi_cat_drop/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Home screen, Cat Book, Settings, and Game screen render cleanly', (tester) async {
    final storage = await StorageService.create();

    await tester.pumpWidget(
      MochiCatDropApp(
        storage: storage,
        enablePlatformServices: false,
      ),
    );
    await tester.pumpAndSettle();

    // Home Screen assertions
    expect(find.text('MOCHI CAT'), findsWidgets);
    expect(find.text('PLAY'), findsWidgets);
    expect(find.textContaining('Cat Book'), findsOneWidget);
    expect(find.text('VIP No-Ads'), findsOneWidget);

    // Open VIP Pack Dialog from Home Screen
    await tester.tap(find.text('VIP No-Ads'));
    await tester.pumpAndSettle();
    expect(find.text('VIP NO-ADS'), findsWidgets);
    expect(find.textContaining('ไร้โฆษณา 100%'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // Open Settings Dialog
    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pumpAndSettle();
    expect(find.text('SETTINGS'), findsWidgets);
    expect(find.textContaining('Restore Purchases'), findsOneWidget);

    // Close Settings
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // Open Cat Book Screen
    await tester.tap(find.textContaining('Cat Book'));
    await tester.pumpAndSettle();
    expect(find.text('CAT BOOK'), findsWidgets);
    expect(find.text('Lv.1'), findsOneWidget);

    // Go back Home
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    // Launch Gameplay Screen (tap top fill layer of OutlinedMochiText)
    await tester.tap(find.text('PLAY').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('SCORE'), findsOneWidget);
    expect(find.text('FEVER'), findsWidgets);
    expect(find.text('Shake'), findsWidgets);
    expect(find.text('Remove'), findsWidgets);
    expect(find.text('Upgrade'), findsWidgets);
  });
}
