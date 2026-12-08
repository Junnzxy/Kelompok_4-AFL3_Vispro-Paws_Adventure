import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paws_adventure/data/services/expedition_service.dart';
import 'package:paws_adventure/data/services/shop_service.dart';
import 'package:paws_adventure/dependencies.dart';
import 'package:paws_adventure/domain/models/pet_model.dart';
import 'package:paws_adventure/domain/rules.dart';
import 'package:paws_adventure/domain/use_cases/feed_pet_usecase.dart';
import 'package:paws_adventure/main.dart';
import 'package:paws_adventure/ui/wallet/wallet_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<Dependencies> createDeps({double expeditionFailureRate = 0}) async {
    SharedPreferences.setMockInitialValues({});
    return Dependencies.create(
      shopService: ShopService(failureRate: 0, random: Random(0)),
      expeditionService: ExpeditionService(
        failureRate: expeditionFailureRate,
        random: Random(0),
      ),
    );
  }

  test('TC-17 & FR-EKS-04: jam endHour masih Hunger +5 lalu hadiah pending tercipta',
      () async {
    final deps = await createDeps();
    addTearDown(deps.dispose);

    await deps.petRepository.savePets([
      Pet(
        id: 'p1',
        name: 'Momo',
        hunger: 10,
        happiness: 80,
        energy: 80,
        age: 24,
      ),
    ]);
    expect(deps.expeditionViewModel.destinations, isEmpty);
    await deps.expeditionViewModel.loadDestinations();
    final taman = deps.expeditionViewModel.destinations.first;

    await deps.expeditionViewModel.depart(taman);
    expect(deps.expeditionRepository.activeExpeditions, hasLength(1));

    // Maju 4 jam (Jam 1, 2, 3, 4). Jam 4 == endHour tetap proses ekspedisi (Hunger +5 tiap jam).
    for (var i = 0; i < 4; i++) {
      await deps.petViewModel.skipOneHour();
    }

    expect(deps.clockRepository.currentHour, 4);
    expect(deps.petRepository.pets.single.hunger, 30); // 10 + 4*5
    expect(deps.expeditionRepository.activeExpeditions, isEmpty);
    expect(deps.expeditionRepository.pendingRewards, hasLength(1));
  });

  test('TC-21: beberapa pet bisa berekspedisi bersamaan', () async {
    final deps = await createDeps();
    addTearDown(deps.dispose);

    await deps.petRepository.savePets([
      Pet(id: 'p1', name: 'Momo', hunger: 10, happiness: 80, energy: 80, age: 24),
      Pet(
        id: 'p2',
        name: 'Kiki',
        hunger: 10,
        happiness: 80,
        energy: 80,
        age: 72,
        cp: 30,
      ),
    ]);
    await deps.expeditionViewModel.loadDestinations();
    final taman = deps.expeditionViewModel.destinations[0];
    final hutan = deps.expeditionViewModel.destinations[1];

    deps.expeditionViewModel.selectPet('p1');
    await deps.expeditionViewModel.depart(taman);
    deps.expeditionViewModel.selectPet('p2');
    await deps.expeditionViewModel.depart(hutan);

    expect(deps.expeditionRepository.activeExpeditions, hasLength(2));
  });

  test('TC-24 & TC-25: koin dan jam sinkron di semua ViewModel & persisten',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final deps = Dependencies.fromSharedPreferences(
      prefs,
      shopService: ShopService(failureRate: 0, random: Random(0)),
      expeditionService: ExpeditionService(failureRate: 0, random: Random(0)),
    );

    await deps.petViewModel.adoptPet('Momo');
    await deps.petViewModel.feedSelectedPet('biskuit');
    // Sahabat Pertama (+10) -> 110 koin.
    await deps.petViewModel.skipOneHour();

    expect(deps.petViewModel.balance, 110);
    expect(deps.shopViewModel.balance, 110);
    expect(deps.walletViewModel.balance, 110);
    expect(deps.expeditionViewModel.balance, 110);
    expect(deps.achievementViewModel.balance, 110);

    expect(deps.petViewModel.currentHour, 1);
    expect(deps.shopViewModel.currentHour, 1);
    expect(deps.walletViewModel.currentHour, 1);
    expect(deps.expeditionViewModel.currentHour, 1);
    expect(deps.achievementViewModel.currentHour, 1);

    await Future<void>.delayed(Duration.zero);
    deps.dispose();

    // Muat ulang dari SharedPreferences yang sama (TC-25).
    final reopened = Dependencies.fromSharedPreferences(
      prefs,
      shopService: ShopService(failureRate: 0, random: Random(0)),
      expeditionService: ExpeditionService(failureRate: 0, random: Random(0)),
    );
    addTearDown(reopened.dispose);

    expect(reopened.petViewModel.balance, 110);
    expect(reopened.petViewModel.currentHour, 1);
    expect(reopened.achievementRepository.isUnlocked('sahabat_pertama'), isTrue);
    expect(
      reopened.achievementRepository.findById('sahabat_pertama')?.unlockedHour,
      0,
    );
  });

  test('Integrasi penuh TC-03, TC-05, TC-09, TC-10, TW-10 lintas Modul A-B-C',
      () async {
    final deps = await createDeps();
    addTearDown(deps.dispose);

    // UI-01 / Adopsi pet pertama
    await deps.petViewModel.adoptPet('Momo');
    final p1 = deps.petRepository.pets.single;

    // TC-03: feed Biskuit 2x -> ke-1 sukses (Sahabat Pertama +10), ke-2 "Masih kenyang"
    expect(await deps.petViewModel.feedSelectedPet('biskuit'), isTrue);
    expect(await deps.petViewModel.feedSelectedPet('biskuit'), isFalse);
    expect(deps.petViewModel.snackBarMessage, 'Masih kenyang');
    expect(deps.walletRepository.balance, 110);

    // TC-05: buat pet sakit lalu sembuhkan dengan Obat -> Dokter Hewan +15
    await deps.petRepository.savePets([
      p1.copyWith(hunger: 85, happiness: 50, energy: 50),
    ]);
    deps.inventoryRepository.addItem(Rules.obatItem, 1);
    expect(await deps.petViewModel.feedSelectedPet('obat'), isTrue);
    expect(deps.achievementRepository.isUnlocked('dokter_hewan'), isTrue);

    // TC-09 & TC-10: umur 24 Remaja bisa adopsi pet ke-2, lalu umur 72 & CP 30 Dewasa
    await deps.petRepository.savePets([
      deps.petRepository.pets.single.copyWith(age: 24, cp: 29, hunger: 20),
    ]);
    deps.walletRepository.addTransaction(
      hour: 1,
      amount: 100,
      description: 'Bonus uji',
    );
    expect(await deps.petViewModel.adoptPet('Kiki'), isTrue);
    expect(deps.petRepository.pets, hasLength(2));

    // Capai Dewasa -> Tumbuh Dewasa +40
    await deps.petRepository.savePets([
      deps.petRepository.pets.first.copyWith(age: 72, cp: 29, hunger: 20),
      deps.petRepository.pets[1],
    ]);
    await deps.petViewModel.feedSelectedPet('biskuit');
    expect(deps.petRepository.pets.first.stage, PetStage.adult);
    expect(deps.achievementRepository.isUnlocked('tumbuh_dewasa'), isTrue);

    // TW-10: Energy turun ke 0 saat skipOneHour -> tidur paksa 3 jam -> tolak ekspedisi
    await deps.petRepository.savePets([
      deps.petRepository.pets.first.copyWith(hunger: 10, happiness: 80, energy: 5),
      deps.petRepository.pets[1],
    ]);
    await deps.petViewModel.skipOneHour();
    expect(deps.petRepository.pets.first.energy, 0);
    expect(deps.petRepository.pets.first.remainingSleepHours, 3);

    await deps.expeditionViewModel.loadDestinations();
    deps.expeditionViewModel.selectPet(deps.petRepository.pets.first.id);
    await deps.expeditionViewModel
        .depart(deps.expeditionViewModel.destinations.first);
    expect(deps.expeditionViewModel.message, 'Sedang tidur');
  });

  testWidgets('UI-07: banner pencapaian muncul di atas layar Dompet',
      (WidgetTester tester) async {
    final deps = await createDeps();
    addTearDown(deps.dispose);

    await deps.petViewModel.adoptPet('Momo');
    await tester.pumpWidget(PawsAdventureApp(dependencies: deps));
    await tester.pumpAndSettle();

    // Buka layar Wallet lewat chip koin.
    await tester.tap(find.byType(ActionChip).first);
    await tester.pumpAndSettle();
    expect(find.byType(WalletScreen), findsOneWidget);

    // Picu pencapaian saat sedang di layar Wallet.
    await deps.petViewModel.feedPetUseCase(
      petId: deps.petRepository.pets.single.id,
      item: FeedItem.biskuit,
    );
    await tester.pump();

    expect(find.text('Pencapaian Terbuka!'), findsOneWidget);
    expect(find.text('Sahabat Pertama (+10 koin)'), findsOneWidget);
  });

  testWidgets(
      'Layout semua layar (Expeditions, Achievements, Wallet, UI-07) bebas overflow',
      (WidgetTester tester) async {
    for (final size in const [Size(360, 640), Size(1280, 720)]) {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final deps = await createDeps();
      addTearDown(deps.dispose);

      // Siapkan state: 1 pet Remaja, 1 ekspedisi selesai -> pending reward, dan 1 ekspedisi aktif.
      await deps.petRepository.savePets([
        Pet(
          id: 'p1',
          name: 'Momo',
          hunger: 20,
          happiness: 80,
          energy: 80,
          age: 24,
        ),
        Pet(
          id: 'p2',
          name: 'Kiki',
          hunger: 0,
          happiness: 80,
          energy: 90,
          age: 24,
        ),
      ]);

      await tester.pumpWidget(
        PawsAdventureApp(key: ValueKey(size), dependencies: deps),
      );
      await tester.pumpAndSettle();

      // Buka tab Expeditions -> tunggu loadDestinations (1 detik di real clock/pump).
      await tester.tap(find.text('Expeditions'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Taman Kota'), findsOneWidget);
      expect(find.text('Hutan Bambu'), findsOneWidget);

      // Berangkatkan p1 ke Taman Kota -> selesai setelah 4 jam, lalu berangkatkan p2 agar ada aktif + pending.
      await tester.tap(find.text('Depart').first);
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await deps.petViewModel.skipOneHour();
      }
      await tester.tap(find.text('Kiki'));
      await tester.pump();
      await tester.tap(find.text('Depart').first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Claim'), 200);
      expect(find.text('Claim'), findsOneWidget);
      await tester.scrollUntilVisible(find.textContaining('Sisa 4 jam'), -200);
      expect(find.textContaining('Sisa 4 jam'), findsOneWidget);

      // Buka tab Achievements.
      await tester.tap(find.text('Achievements'));
      await tester.pumpAndSettle();
      expect(find.text('Terbuka 0/6'), findsOneWidget);

      // Buka Wallet & picu banner pencapaian UI-07 di atas Wallet.
      await tester.tap(find.byType(ActionChip).first);
      await tester.pumpAndSettle();
      expect(find.byType(WalletScreen), findsOneWidget);

      await deps.petViewModel.feedPetUseCase(
        petId: 'p1',
        item: FeedItem.biskuit,
      );
      await tester.pump();
      expect(find.text('Pencapaian Terbuka!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
