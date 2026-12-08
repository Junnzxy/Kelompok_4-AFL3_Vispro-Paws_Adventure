import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:paws_adventure/data/repositories/expedition_repository_impl.dart';
import 'package:paws_adventure/data/services/expedition_service.dart';
import 'package:paws_adventure/data/services/storage_service.dart';
import 'package:paws_adventure/domain/models/destination.dart';
import 'package:paws_adventure/domain/models/expedition.dart';
import 'package:paws_adventure/domain/models/inventory_entry.dart';
import 'package:paws_adventure/domain/models/pet_model.dart';
import 'package:paws_adventure/domain/result.dart';
import 'package:paws_adventure/domain/rules.dart';
import 'package:paws_adventure/domain/rules_expedition.dart';
import 'package:paws_adventure/domain/use_cases/achievement_tracker.dart';
import 'package:paws_adventure/domain/use_cases/advance_time_usecase.dart';
import 'package:paws_adventure/domain/use_cases/claim_reward_use_case.dart';
import 'package:paws_adventure/domain/use_cases/feed_pet_usecase.dart';
import 'package:paws_adventure/domain/use_cases/play_pet_usecase.dart';
import 'package:paws_adventure/domain/use_cases/start_expedition_use_case.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_achievement_repository.dart';
import '../fakes/fake_expedition_repository.dart';
import '../fakes/fake_game_clock_repository.dart';
import '../fakes/fake_inventory_repository.dart';
import '../fakes/fake_pet_repository.dart';
import '../fakes/fake_wallet_repository.dart';
import '../fakes/test_items.dart';

void main() {
  const taman = Destination(
    id: 'taman',
    name: 'Taman Kota',
    hours: 4,
    minEnergy: 40,
    energyCost: 30,
    minStage: PetStage.teen,
    coinMin: 10,
    coinMax: 25,
  );
  const hutan = Destination(
    id: 'hutan',
    name: 'Hutan Bambu',
    hours: 8,
    minEnergy: 60,
    energyCost: 50,
    minStage: PetStage.adult,
    coinMin: 30,
    coinMax: 60,
  );

  Future<StorageService> freshStorage() async {
    SharedPreferences.setMockInitialValues({});
    return StorageService.create();
  }

  group('StartExpeditionUseCase (TC-18 & TW-10)', () {
    late FakePetRepository petRepo;
    late FakeGameClockRepository clockRepo;
    late FakeExpeditionRepository expRepo;
    late StartExpeditionUseCase useCase;

    setUp(() {
      petRepo = FakePetRepository();
      clockRepo = FakeGameClockRepository(5);
      expRepo = FakeExpeditionRepository();
      useCase = StartExpeditionUseCase(
        petRepository: petRepo,
        clockRepository: clockRepo,
        expeditionRepository: expRepo,
        generateExpeditionId: () => 'exp_1',
      );
    });

    test('TC-18: validasi berurutan menolak syarat yang tidak terpenuhi',
        () async {
      // (2) Bayi ditolak ke Taman Kota ("Butuh tahap Remaja")
      await petRepo.savePets([
        Pet(id: 'p1', name: 'Momo', hunger: 20, happiness: 80, energy: 80),
      ]);
      final babyErr = await useCase.execute(petId: 'p1', destination: taman);
      expect((babyErr as Err).message, 'Butuh tahap Remaja');

      // (2) Remaja ditolak ke Hutan Bambu ("Butuh tahap Dewasa")
      await petRepo.savePets([
        Pet(
          id: 'p1',
          name: 'Momo',
          hunger: 20,
          happiness: 80,
          energy: 80,
          age: 24,
        ),
      ]);
      final teenToForestErr =
          await useCase.execute(petId: 'p1', destination: hutan);
      expect((teenToForestErr as Err).message, 'Butuh tahap Dewasa');

      // (3) Remaja Lapar/Sakit -> "Peliharaan harus sehat dulu"
      await petRepo.savePets([
        Pet(
          id: 'p1',
          name: 'Momo',
          hunger: 55,
          happiness: 80,
          energy: 80,
          age: 24,
        ),
      ]);
      final hungryErr = await useCase.execute(petId: 'p1', destination: taman);
      expect((hungryErr as Err).message, 'Peliharaan harus sehat dulu');

      // (4) Remaja sehat tapi energi < 40 -> "Energi kurang"
      await petRepo.savePets([
        Pet(
          id: 'p1',
          name: 'Momo',
          hunger: 20,
          happiness: 80,
          energy: 35,
          age: 24,
        ),
      ]);
      final lowEnergyErr =
          await useCase.execute(petId: 'p1', destination: taman);
      expect((lowEnergyErr as Err).message, 'Energi kurang');

      // Lolos -> energi berkurang 30, startHour=5, endHour=9
      await petRepo.savePets([
        Pet(
          id: 'p1',
          name: 'Momo',
          hunger: 20,
          happiness: 80,
          energy: 80,
          age: 24,
        ),
      ]);
      final ok = await useCase.execute(petId: 'p1', destination: taman);
      expect(ok, isA<Ok<Expedition>>());
      expect(petRepo.pets.single.energy, 50);
      expect(expRepo.activeExpeditions.single.startHour, 5);
      expect(expRepo.activeExpeditions.single.endHour, 9);

      // (1) Sedang berekspedisi -> "Sedang berekspedisi"
      final alreadyErr = await useCase.execute(petId: 'p1', destination: taman);
      expect((alreadyErr as Err).message, 'Sedang berekspedisi');
    });

    test('TW-10: pet yang sedang tidur ditolak berangkat ekspedisi', () async {
      await petRepo.savePets([
        Pet(
          id: 'p1',
          name: 'Momo',
          hunger: 20,
          happiness: 80,
          energy: 80,
          age: 24,
          remainingSleepHours: 3,
        ),
      ]);

      final err = await useCase.execute(petId: 'p1', destination: taman);
      expect((err as Err).message, 'Sedang tidur');
    });
  });

  group('ClaimRewardUseCase (TC-19 & TC-20)', () {
    test('TC-19: failureRate 1.0 gagal klaim, hadiah tetap pending', () async {
      final storage = await freshStorage();
      final expRepo = ExpeditionRepositoryImpl(
        ExpeditionService(failureRate: 1.0, random: Random(0)),
        storage,
      );
      final walletRepo = FakeWalletRepository();
      final inventoryRepo = FakeInventoryRepository();
      final clockRepo = FakeGameClockRepository(10);

      await expRepo.addExpedition(
        const Expedition(
          id: 'exp_1',
          petId: 'p1',
          petName: 'Momo',
          destinationId: 'taman',
          destinationName: 'Taman Kota',
          startHour: 6,
          endHour: 10,
        ),
      );
      await expRepo.completeFinishedExpeditions(10);
      expect(expRepo.pendingRewards, hasLength(1));

      final useCase = ClaimRewardUseCase(
        expeditionRepository: expRepo,
        walletRepository: walletRepo,
        inventoryRepository: inventoryRepo,
        clockRepository: clockRepo,
      );

      final result = await useCase.execute(expRepo.pendingRewards.single);

      expect((result as Err).message, 'Gagal mengambil hadiah, coba lagi');
      expect(expRepo.pendingRewards, hasLength(1));
      expect(expRepo.claimedCount, 0);
      expect(walletRepo.balance, 100);
      expect(walletRepo.transactions, isEmpty);
      expect(inventoryRepo.totalCount, 0);
    });

    test(
        'TC-20: tas penuh dengan failureRate 0 & Random(0) menukar item dengan 50% harga',
        () async {
      final storage = await freshStorage();
      final expRepo = ExpeditionRepositoryImpl(
        ExpeditionService(failureRate: 0.0, random: Random(0)),
        storage,
      );
      final walletRepo = FakeWalletRepository();
      // Isi tas penuh 10/10.
      final inventoryRepo = FakeInventoryRepository([
        const InventoryEntry(item: biskuit, quantity: Rules.inventoryCapacity),
      ]);
      final clockRepo = FakeGameClockRepository(12);

      await expRepo.addExpedition(
        const Expedition(
          id: 'exp_hutan',
          petId: 'p1',
          petName: 'Momo',
          destinationId: 'hutan',
          destinationName: 'Hutan Bambu',
          startHour: 4,
          endHour: 12,
        ),
      );
      await expRepo.completeFinishedExpeditions(12);

      final useCase = ClaimRewardUseCase(
        expeditionRepository: expRepo,
        walletRepository: walletRepo,
        inventoryRepository: inventoryRepo,
        clockRepository: clockRepo,
      );

      final reward = expRepo.pendingRewards.single;
      // Panggil ganda serentak; penanda proses mencegah klaim ganda.
      final results = await Future.wait([
        useCase.execute(reward),
        useCase.execute(reward),
      ]);

      final first = results.first as Ok<ClaimRewardOutcome?>;
      expect(first.value, isNotNull);
      // Random(0) untuk hutan menghasilkan 53 koin dan item 'obat' (harga 40 -> 50% = 20).
      expect(first.value!.coins, 53);
      expect(first.value!.bagFullCoins, 20);
      expect(results[1], isA<Ok<ClaimRewardOutcome?>>());
      expect((results[1] as Ok<ClaimRewardOutcome?>).value, isNull);

      expect(walletRepo.balance, 100 + 53 + 20);
      expect(
        walletRepo.transactions.map((t) => t.description).toList(),
        ['Hadiah ekspedisi Hutan Bambu', 'Hadiah (tas penuh)'],
      );
      expect(inventoryRepo.totalCount, 10);
      expect(expRepo.pendingRewards, isEmpty);
      expect(expRepo.claimedCount, 1);
    });
  });

  group('AchievementTracker (TC-22 & TW-04)', () {
    test('TC-22: setiap pencapaian terbuka tepat satu kali tanpa berulang',
        () async {
      final petRepo = FakePetRepository([
        Pet(id: 'p1', name: 'Momo', hunger: 85, happiness: 80, energy: 80),
      ]);
      final clockRepo = FakeGameClockRepository(1);
      final walletRepo = FakeWalletRepository(startBalance: 290);
      final expRepo = FakeExpeditionRepository();
      final achRepo = FakeAchievementRepository();
      final invRepo = FakeInventoryRepository([
        const InventoryEntry(item: obat, quantity: 2),
        const InventoryEntry(item: biskuit, quantity: 2),
      ]);

      final tracker = AchievementTracker(
        achievementRepository: achRepo,
        petRepository: petRepo,
        walletRepository: walletRepo,
        expeditionRepository: expRepo,
        clockRepository: clockRepo,
      );
      addTearDown(tracker.dispose);

      final feed = FeedPetUseCase(
        petRepository: petRepo,
        clockRepository: clockRepo,
        getItemCount: invRepo.quantityOf,
        consumeItem: (id) {
          final res = invRepo.removeOne(id);
          if (res case Err(:final message)) return message;
          return null;
        },
        onPetFed: tracker.onPetFed,
      );

      // Feed Obat saat Sakit -> Sahabat Pertama (+10 -> 300) memicu Juragan (+20 -> 320),
      // dan Dokter Hewan (+15 -> 335).
      await feed(petId: 'p1', item: FeedItem.obat);

      expect(achRepo.isUnlocked(ExpeditionRules.sahabatPertamaId), isTrue);
      expect(achRepo.isUnlocked(ExpeditionRules.dokterHewanId), isTrue);
      expect(achRepo.isUnlocked(ExpeditionRules.juraganId), isTrue);
      expect(walletRepo.balance, 290 + 10 + 15 + 20);

      // Feed lagi -> tidak boleh terbuka ulang.
      clockRepo.currentHour = 2;
      await feed(petId: 'p1', item: FeedItem.biskuit);

      final achievementTx = walletRepo.transactions
          .where((t) => t.description.startsWith('Pencapaian:'))
          .toList();
      expect(achievementTx, hasLength(3));
      expect(walletRepo.balance, 335);
    });

    test('TW-04: Play ke-3 berturut-turut memberi +10 koin dan memicu Juragan',
        () async {
      final petRepo = FakePetRepository([
        Pet(id: 'p1', name: 'Momo', hunger: 20, happiness: 80, energy: 80),
      ]);
      final clockRepo = FakeGameClockRepository(0);
      final walletRepo = FakeWalletRepository(startBalance: 285);
      final expRepo = FakeExpeditionRepository();
      final achRepo = FakeAchievementRepository();

      final tracker = AchievementTracker(
        achievementRepository: achRepo,
        petRepository: petRepo,
        walletRepository: walletRepo,
        expeditionRepository: expRepo,
        clockRepository: clockRepo,
      );
      addTearDown(tracker.dispose);

      final play = PlayPetUseCase(
        petRepository: petRepo,
        clockRepository: clockRepo,
        onCoinTransaction: ({
          required int hour,
          required int amount,
          required String description,
        }) {
          final res = walletRepo.addTransaction(
            hour: hour,
            amount: amount,
            description: description,
          );
          if (res case Err(:final message)) return message;
          return null;
        },
      );

      await play(petId: 'p1'); // 285 + 3 = 288
      await play(petId: 'p1'); // 288 + 3 = 291
      final third = await play(petId: 'p1'); // 291 + 3 + 10 = 304 -> Juragan +20 = 324

      expect(third.coinsEarned, 13);
      expect(achRepo.isUnlocked(ExpeditionRules.juraganId), isTrue);
      expect(walletRepo.balance, 324);

      // Waktu maju mereset streak.
      final advance = AdvanceTimeUseCase(
        petRepository: petRepo,
        clockRepository: clockRepo,
      );
      await advance(hours: 1);
      expect(petRepo.playStreakCount, 0);
    });
  });
}
