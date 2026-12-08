import 'package:flutter_test/flutter_test.dart';
import 'package:paws_adventure/domain/models/inventory_entry.dart';
import 'package:paws_adventure/domain/models/pet_model.dart';
import 'package:paws_adventure/domain/result.dart';
import 'package:paws_adventure/domain/use_cases/adopt_pet_usecase.dart';
import 'package:paws_adventure/domain/use_cases/advance_time_usecase.dart';
import 'package:paws_adventure/domain/use_cases/feed_pet_usecase.dart';
import 'package:paws_adventure/domain/use_cases/play_pet_usecase.dart';
import 'package:paws_adventure/domain/use_cases/sleep_pet_usecase.dart';

import '../fakes/fake_game_clock_repository.dart';
import '../fakes/fake_inventory_repository.dart';
import '../fakes/fake_pet_repository.dart';
import '../fakes/fake_wallet_repository.dart';
import '../fakes/test_items.dart';

void main() {
  late FakePetRepository petRepo;
  late FakeGameClockRepository clockRepo;
  late FakeWalletRepository walletRepo;
  late FakeInventoryRepository inventoryRepo;

  String? recordCoinChange({
    required int hour,
    required int amount,
    required String description,
  }) {
    final result = walletRepo.addTransaction(
      hour: hour,
      amount: amount,
      description: description,
    );
    if (result case Err(:final message)) return message;
    return null;
  }

  String? consumeInventoryItem(String itemId) {
    final result = inventoryRepo.removeOne(itemId);
    if (result case Err(:final message)) return message;
    return null;
  }

  AdvanceTimeUseCase buildAdvanceTime() => AdvanceTimeUseCase(
        petRepository: petRepo,
        clockRepository: clockRepo,
        onAllowance: (hour, amount, description) {
          walletRepo.addTransaction(
            hour: hour,
            amount: amount,
            description: description,
          );
        },
      );

  SleepPetUseCase buildSleep() => SleepPetUseCase(
        petRepository: petRepo,
        advanceTimeUseCase: buildAdvanceTime(),
      );

  AdoptPetUseCase buildAdopt() => AdoptPetUseCase(
        petRepository: petRepo,
        clockRepository: clockRepo,
        getBalance: () => walletRepo.balance,
        onCoinTransaction: recordCoinChange,
      );

  FeedPetUseCase buildFeed({
    void Function({
      required Pet updatedPet,
      required bool wasSick,
      required bool usedObat,
    })? onPetFed,
  }) =>
      FeedPetUseCase(
        petRepository: petRepo,
        clockRepository: clockRepo,
        getItemCount: inventoryRepo.quantityOf,
        consumeItem: consumeInventoryItem,
        onPetFed: onPetFed,
      );

  PlayPetUseCase buildPlay() => PlayPetUseCase(
        petRepository: petRepo,
        clockRepository: clockRepo,
        hasBola: () => inventoryRepo.quantityOf('bola') > 0,
        onCoinTransaction: recordCoinChange,
      );

  setUp(() {
    petRepo = FakePetRepository([Pet.initial(id: 'p1', name: 'Momo')]);
    clockRepo = FakeGameClockRepository(0);
    walletRepo = FakeWalletRepository();
    inventoryRepo = FakeInventoryRepository([
      const InventoryEntry(item: biskuit, quantity: 2),
    ]);
  });

  test('TC-01: S0, Skip 1 jam 3 kali → Jam 3, Lapar 50, status Lapar, tahap Bayi',
      () async {
    final advance = buildAdvanceTime();

    await advance();
    await advance();
    final res = await advance();

    final pet = res.pets.single;
    expect(res.newHour, 3);
    expect(pet.hunger, 50);
    expect(pet.happiness, 65);
    expect(pet.energy, 65);
    expect(pet.age, 3);
    expect(pet.status, PetStatus.lapar);
    expect(pet.stage, PetStage.baby);
  });

  test('TC-02: S0, Play → Senang 95, Energi 70, Lapar 25, CP 1, Koin 103 (+3 Main)',
      () async {
    final result = await buildPlay()(petId: 'p1');

    expect(result.isSuccess, isTrue);
    expect(result.pet!.happiness, 95);
    expect(result.pet!.energy, 70);
    expect(result.pet!.hunger, 25);
    expect(result.pet!.cp, 1);
    expect(walletRepo.balance, 103);
    expect(walletRepo.transactions.single.description, 'Main');
    expect(clockRepo.currentHour, 0);
  });

  test('Play dengan Bola memberi bonus +25 Senang', () async {
    await petRepo.savePets([
      Pet(id: 'p1', name: 'Momo', hunger: 20, happiness: 50, energy: 80),
    ]);
    inventoryRepo = FakeInventoryRepository([
      const InventoryEntry(item: bola, quantity: 1),
    ]);

    final result = await buildPlay()(petId: 'p1');

    expect(result.isSuccess, isTrue);
    expect(result.pet!.happiness, 75);
  });

  test('TC-03: S0, feed Biskuit 2x → pertama sukses, kedua "Masih kenyang"',
      () async {
    final feed = buildFeed();

    final first = await feed(petId: 'p1', item: FeedItem.biskuit);
    expect(first.isSuccess, isTrue);
    expect(first.pet!.hunger, 5);
    expect(first.pet!.cp, 1);
    expect(inventoryRepo.quantityOf('biskuit'), 1);

    final second = await feed(petId: 'p1', item: FeedItem.biskuit);
    expect(second.isSuccess, isFalse);
    expect(second.errorMessage, 'Masih kenyang');
    expect(inventoryRepo.quantityOf('biskuit'), 1);
    expect(petRepo.pets.single.cp, 1);
  });

  test('TC-04 & TC-05: Sakit tolak Play & Biskuit, sembuh dengan Obat',
      () async {
    await petRepo.savePets([
      Pet(id: 'p1', name: 'Momo', hunger: 75, happiness: 50, energy: 50),
    ]);
    inventoryRepo = FakeInventoryRepository([
      const InventoryEntry(item: biskuit, quantity: 1),
      const InventoryEntry(item: obat, quantity: 1),
    ]);

    await buildAdvanceTime()();
    final sickPet = petRepo.pets.single;
    expect(sickPet.hunger, 85);
    expect(sickPet.happiness, 45);
    expect(sickPet.energy, 45);
    expect(sickPet.status, PetStatus.sakit);

    final playRejected = await buildPlay()(petId: 'p1');
    expect(playRejected.isSuccess, isFalse);
    expect(playRejected.errorMessage, 'Sedang sakit');

    final feedRejected = await buildFeed()(petId: 'p1', item: FeedItem.biskuit);
    expect(feedRejected.isSuccess, isFalse);
    expect(feedRejected.errorMessage, 'Sedang sakit, beri Obat dulu');

    var dokHewanTriggered = false;
    final heal = await buildFeed(
      onPetFed: ({required updatedPet, required wasSick, required usedObat}) {
        dokHewanTriggered = wasSick && usedObat && !updatedPet.isSick;
      },
    )(petId: 'p1', item: FeedItem.obat);

    expect(heal.isSuccess, isTrue);
    expect(heal.pet!.hunger, 55);
    expect(heal.pet!.happiness, 75);
    expect(heal.pet!.status, PetStatus.lapar);
    expect(heal.pet!.cp, 1);
    expect(inventoryRepo.quantityOf('obat'), 0);
    expect(dokHewanTriggered, isTrue);
  });

  test('TC-06: Sakit 24 jam beruntun → kabur, koin & tas tetap, bisa adopsi gratis',
      () async {
    await petRepo.savePets([
      Pet(id: 'p1', name: 'Momo', hunger: 80, happiness: 80, energy: 80),
    ]);
    final advance = buildAdvanceTime();

    for (var i = 0; i < 23; i++) {
      final step = await advance();
      expect(step.runAwayMessages, isEmpty);
      expect(petRepo.pets, hasLength(1));
    }

    final hour24 = await advance();
    expect(hour24.runAwayMessages, ['Momo kabur karena tidak dirawat']);
    expect(petRepo.pets, isEmpty);
    expect(walletRepo.balance, 120); // +20 uang saku di Jam 24 (FR-WKT-04)
    expect(inventoryRepo.quantityOf('biskuit'), 2);

    // FR-PET-08: adopsi gratis saat 0 pet
    final freeAdopt = await buildAdopt()(id: 'p2', name: 'Ciko');
    expect(freeAdopt.isSuccess, isTrue);
    expect(walletRepo.balance, 120);
  });

  test('TC-07: Jam 5, P1 tidur 3 jam → Jam 8, P1 Energi 100, P2 ikut berubah',
      () async {
    clockRepo = FakeGameClockRepository(5);
    await petRepo.savePets([
      Pet(id: 'p1', name: 'Momo', hunger: 30, happiness: 70, energy: 50, age: 10),
      Pet(id: 'p2', name: 'Kiki', hunger: 20, happiness: 80, energy: 80, age: 4),
    ]);

    final sleepRes = await buildSleep()(petId: 'p1');

    expect(sleepRes.isSuccess, isTrue);
    expect(clockRepo.currentHour, 8);

    final p1 = petRepo.pets[0];
    final p2 = petRepo.pets[1];
    expect(p1.energy, 100);
    expect(p1.hunger, 45);
    expect(p1.happiness, 70);
    expect(p1.age, 13);

    expect(p2.hunger, 50);
    expect(p2.happiness, 65);
    expect(p2.energy, 65);
    expect(p2.age, 7);
  });

  test('TC-08: Jam 22, Sleep → Jam 25, Uang saku +20 tercatat di Jam 24',
      () async {
    clockRepo = FakeGameClockRepository(22);
    await petRepo.savePets([
      Pet(id: 'p1', name: 'Momo', hunger: 20, happiness: 80, energy: 40),
    ]);

    final res = await buildSleep()(petId: 'p1');

    expect(res.isSuccess, isTrue);
    expect(clockRepo.currentHour, 25);
    expect(walletRepo.balance, 120);
    expect(walletRepo.transactions.single.hour, 24);
    expect(walletRepo.transactions.single.amount, 20);
    expect(walletRepo.transactions.single.description, 'Uang saku');
  });

  test('TC-09: Umur 24 → Remaja (Play +5); Umur 72 & CP 30 → Dewasa', () async {
    await petRepo.savePets([
      Pet(id: 'p1', name: 'Momo', hunger: 20, happiness: 80, energy: 80, age: 23),
    ]);
    await buildAdvanceTime()();
    expect(petRepo.pets.single.stage, PetStage.teen);

    final teenPlay = await buildPlay()(petId: 'p1');
    expect(teenPlay.coinsEarned, 5);

    await petRepo.savePets([
      Pet(
        id: 'p2',
        name: 'Kiki',
        hunger: 30,
        happiness: 80,
        energy: 80,
        age: 72,
        cp: 29,
      ),
    ]);
    final fed = await buildFeed()(petId: 'p2', item: FeedItem.biskuit);
    expect(fed.isSuccess, isTrue);
    expect(fed.pet!.cp, 30);
    expect(fed.pet!.stage, PetStage.adult);
  });

  test('TC-10: syarat Remaja, biaya 150 Adopsi, dan maksimal 3 peliharaan',
      () async {
    final adopt = buildAdopt();

    // (a) Hanya ada pet Bayi
    final needTeen = await adopt(id: 'p2', name: 'Kiki');
    expect(needTeen.isSuccess, isFalse);
    expect(needTeen.errorMessage, 'Butuh peliharaan Remaja');

    // (b) 1 pet Remaja, 200 koin → adopsi ke-2 sukses, koin jadi 50
    await petRepo.savePets([petRepo.pets.single.copyWith(age: 24)]);
    walletRepo = FakeWalletRepository(startBalance: 200);
    final second = await adopt(id: 'p2', name: 'Kiki');
    expect(second.isSuccess, isTrue);
    expect(walletRepo.balance, 50);
    expect(walletRepo.transactions.last.description, 'Adopsi Kiki');

    // (c) Adopsi ke-3 sukses, ke-4 ditolak "Maksimal 3 peliharaan"
    walletRepo = FakeWalletRepository(startBalance: 200);
    final third = await adopt(id: 'p3', name: 'Bubu');
    expect(third.isSuccess, isTrue);

    final fourth = await adopt(id: 'p4', name: 'Lala');
    expect(fourth.isSuccess, isFalse);
    expect(fourth.errorMessage, 'Maksimal 3 peliharaan');
  });

  test('TC-16: Vitamin hanya boleh 1x per hari per peliharaan', () async {
    await petRepo.savePets([
      Pet(id: 'p1', name: 'Momo', hunger: 20, happiness: 80, energy: 30),
    ]);
    inventoryRepo = FakeInventoryRepository([
      const InventoryEntry(item: vitamin, quantity: 2),
    ]);

    final feed = buildFeed();
    final first = await feed(petId: 'p1', item: FeedItem.vitamin);
    expect(first.isSuccess, isTrue);
    expect(first.pet!.energy, 70);
    expect(first.pet!.cp, 1);

    final second = await feed(petId: 'p1', item: FeedItem.vitamin);
    expect(second.isSuccess, isFalse);
    expect(second.errorMessage, 'Sudah minum vitamin hari ini');
    expect(inventoryRepo.quantityOf('vitamin'), 1);
  });
}
