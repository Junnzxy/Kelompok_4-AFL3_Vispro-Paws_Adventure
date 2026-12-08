import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paws_adventure/data/services/expedition_service.dart';
import 'package:paws_adventure/data/services/shop_service.dart';
import 'package:paws_adventure/dependencies.dart';
import 'package:paws_adventure/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Aplikasi membuka UI-01 lalu menampilkan 4 tab setelah adopsi',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final deps = await Dependencies.create(
      shopService: ShopService(failureRate: 0),
      expeditionService: ExpeditionService(failureRate: 0),
    );
    addTearDown(deps.dispose);

    await tester.pumpWidget(PawsAdventureApp(dependencies: deps));

    expect(find.text('Adopsi Peliharaan Pertama'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.enterText(find.byType(TextField), 'Momo');
    await tester.tap(find.text('Adopsi Gratis'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Pets'), findsOneWidget);
    expect(find.text('Shop'), findsOneWidget);
    expect(find.text('Expeditions'), findsOneWidget);
    expect(find.text('Achievements'), findsOneWidget);
  });
}
