import 'package:flutter_test/flutter_test.dart';
import 'package:paws_adventure/domain/models/inventory_entry.dart';
import 'package:paws_adventure/domain/models/pet_model.dart';
import 'package:paws_adventure/domain/result.dart';
import 'package:paws_adventure/domain/use_cases/adopt_pet_usecase.dart';
import 'package:paws_adventure/domain/use_cases/advance_time_usecase.dart';
import 'package:paws_adventure/domain/use_cases/feed_pet_usecase.dart';
import 'package:paws_adventure/domain/use_cases/play_pet_usecase.dart';
import 'package:paws_adventure/domain/use_cases/sleep_pet_usecase.dart';
import 'package:paws_adventure/ui/pets/viewmodels/PetViewModel.dart';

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
  late PetViewModel viewModel;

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

  setUp(() {
    petRepo = FakePetRepository();
    clockRepo = FakeGameClockRepository(0);
    walletRepo = FakeWalletRepository();
    inventoryRepo = FakeInventoryRepository([
      const InventoryEntry(item: biskuit, quantity: 2),
    ]);

    final advanceTime = AdvanceTimeUseCase(
      petRepository: petRepo,
      clockRepository: clockRepo,
    );
    viewModel = PetViewModel(
      petRepository: petRepo,
      clockRepository: clockRepo,
      adoptPetUseCase: AdoptPetUseCase(
        petRepository: petRepo,
        clockRepository: clockRepo,
        getBalance: () => walletRepo.balance,
        onCoinTransaction: recordCoinChange,
      ),
      feedPetUseCase: FeedPetUseCase(
        petRepository: petRepo,
        clockRepository: clockRepo,
        getItemCount: inventoryRepo.quantityOf,
        consumeItem: consumeInventoryItem,
      ),
      playPetUseCase: PlayPetUseCase(
        petRepository: petRepo,
        clockRepository: clockRepo,
        onCoinTransaction: recordCoinChange,
      ),
      sleepPetUseCase: SleepPetUseCase(
        petRepository: petRepo,
        advanceTimeUseCase: advanceTime,
      ),
      advanceTimeUseCase: advanceTime,
      getBalance: () => walletRepo.balance,
      getItemCount: inventoryRepo.quantityOf,
      generatePetId: () => 'p1',
    );
  });

  tearDown(() => viewModel.dispose());

  test('Adopsi pet pertama mengubah needsFirstPet menjadi false', () async {
    expect(viewModel.needsFirstPet, isTrue);

    final ok = await viewModel.adoptPet('Momo');

    expect(ok, isTrue);
    expect(viewModel.needsFirstPet, isFalse);
    expect(viewModel.selectedPet?.name, 'Momo');
    expect(viewModel.snackBarMessage, isNull);
  });

  test('Aksi ditolak mengisi snackBarMessage tanpa exception (NFR-ARS-09)',
      () async {
    await petRepo.savePets([
      Pet(id: 'p1', name: 'Momo', hunger: 20, happiness: 80, energy: 95),
    ]);

    final ok = await viewModel.sleepSelectedPet();

    expect(ok, isFalse);
    expect(viewModel.snackBarMessage, 'Belum mengantuk');

    viewModel.clearMessage();
    expect(viewModel.snackBarMessage, isNull);
  });

  test('skipOneHour memberi notifikasi listener dan tampilkan pesan kabur',
      () async {
    await petRepo.savePets([
      Pet(
        id: 'p1',
        name: 'Momo',
        hunger: 80,
        happiness: 80,
        energy: 80,
        sickHours: 23,
      ),
    ]);
    var notified = 0;
    viewModel.addListener(() => notified++);

    await viewModel.skipOneHour();

    expect(notified, greaterThan(0));
    expect(viewModel.currentHour, 1);
    expect(viewModel.needsFirstPet, isTrue);
    expect(viewModel.snackBarMessage, 'Momo kabur karena tidak dirawat');
  });
}
