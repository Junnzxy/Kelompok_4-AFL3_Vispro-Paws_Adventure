import 'package:shared_preferences/shared_preferences.dart';

import 'data/repositories/achievement_repository_impl.dart';
import 'data/repositories/expedition_repository_impl.dart';
import 'data/repositories/game_clock_repository_impl.dart';
import 'data/repositories/inventory_repository_impl.dart';
import 'data/repositories/pet_repository_impl.dart';
import 'data/repositories/shop_repository_impl.dart';
import 'data/repositories/wallet_repository_impl.dart';
import 'data/services/expedition_service.dart';
import 'data/services/shop_service.dart';
import 'data/services/storage_service.dart';
import 'domain/repositories/achievement_repository.dart';
import 'domain/repositories/expedition_repository.dart';
import 'domain/repositories/game_clock_repository.dart';
import 'domain/repositories/inventory_repository.dart';
import 'domain/repositories/pet_repository.dart';
import 'domain/repositories/shop_repository.dart';
import 'domain/repositories/wallet_repository.dart';
import 'domain/result.dart';
import 'domain/use_cases/achievement_tracker.dart';
import 'domain/use_cases/adopt_pet_usecase.dart';
import 'domain/use_cases/advance_time_usecase.dart';
import 'domain/use_cases/buy_item_use_case.dart';
import 'domain/use_cases/claim_reward_use_case.dart';
import 'domain/use_cases/feed_pet_usecase.dart';
import 'domain/use_cases/play_pet_usecase.dart';
import 'domain/use_cases/sell_item_use_case.dart';
import 'domain/use_cases/sleep_pet_usecase.dart';
import 'domain/use_cases/start_expedition_use_case.dart';
import 'ui/achievements/achievement_view_model.dart';
import 'ui/expeditions/expedition_view_model.dart';
import 'ui/pets/viewmodels/PetViewModel.dart';
import 'ui/shop/shop_view_model.dart';
import 'ui/wallet/wallet_view_model.dart';

/// Wadah dependency tunggal aplikasi (composition root).
class Dependencies {
  Dependencies._({
    required this.petRepository,
    required this.clockRepository,
    required this.walletRepository,
    required this.inventoryRepository,
    required this.shopRepository,
    required this.expeditionRepository,
    required this.achievementRepository,
    required this.achievementTracker,
    required this.petViewModel,
    required this.shopViewModel,
    required this.walletViewModel,
    required this.expeditionViewModel,
    required this.achievementViewModel,
  });

  final PetRepository petRepository;
  final GameClockRepository clockRepository;
  final WalletRepository walletRepository;
  final InventoryRepository inventoryRepository;
  final ShopRepository shopRepository;
  final ExpeditionRepository expeditionRepository;
  final AchievementRepository achievementRepository;
  final AchievementTracker achievementTracker;

  final PetViewModel petViewModel;
  final ShopViewModel shopViewModel;
  final WalletViewModel walletViewModel;
  final ExpeditionViewModel expeditionViewModel;
  final AchievementViewModel achievementViewModel;

  static Future<Dependencies> create({
    ShopService? shopService,
    ExpeditionService? expeditionService,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    return fromSharedPreferences(
      prefs,
      shopService: shopService,
      expeditionService: expeditionService,
    );
  }

  static Dependencies fromSharedPreferences(
    SharedPreferences prefs, {
    ShopService? shopService,
    ExpeditionService? expeditionService,
  }) {
    final storage = StorageService(prefs);

    // Satu instance per repository.
    final petRepo = PetRepositoryImpl(prefs);
    final clockRepo = GameClockRepositoryImpl(prefs);
    final walletRepo = WalletRepositoryImpl(storage);
    final inventoryRepo = InventoryRepositoryImpl(storage);
    final shopRepo = ShopRepositoryImpl(shopService ?? ShopService());
    final expeditionRepo = ExpeditionRepositoryImpl(
      expeditionService ?? ExpeditionService(),
      storage,
    );
    final achievementRepo = AchievementRepositoryImpl(storage);

    final tracker = AchievementTracker(
      achievementRepository: achievementRepo,
      petRepository: petRepo,
      walletRepository: walletRepo,
      expeditionRepository: expeditionRepo,
      clockRepository: clockRepo,
    );

    String? recordCoinTransaction({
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

    // UseCase Modul A dengan seluruh callback tersambung.
    final advanceTimeUseCase = AdvanceTimeUseCase(
      petRepository: petRepo,
      clockRepository: clockRepo,
      isPetOnExpedition: expeditionRepo.isPetOnExpedition,
      onAllowance: (hour, amount, description) {
        walletRepo.addTransaction(
          hour: hour,
          amount: amount,
          description: description,
        );
      },
      onCheckFinishedExpeditions: expeditionRepo.completeFinishedExpeditions,
      onEvaluateAchievements: tracker.evaluateOnTimeAdvance,
    );

    final adoptPetUseCase = AdoptPetUseCase(
      petRepository: petRepo,
      clockRepository: clockRepo,
      getBalance: () => walletRepo.balance,
      onCoinTransaction: recordCoinTransaction,
      onPetAdopted: tracker.onPetAdopted,
    );

    final feedPetUseCase = FeedPetUseCase(
      petRepository: petRepo,
      clockRepository: clockRepo,
      isPetOnExpedition: expeditionRepo.isPetOnExpedition,
      getItemCount: inventoryRepo.quantityOf,
      consumeItem: consumeInventoryItem,
      onPetFed: tracker.onPetFed,
    );

    final playPetUseCase = PlayPetUseCase(
      petRepository: petRepo,
      clockRepository: clockRepo,
      isPetOnExpedition: expeditionRepo.isPetOnExpedition,
      hasBola: () => inventoryRepo.quantityOf('bola') > 0,
      onCoinTransaction: recordCoinTransaction,
    );

    final sleepPetUseCase = SleepPetUseCase(
      petRepository: petRepo,
      advanceTimeUseCase: advanceTimeUseCase,
      isPetOnExpedition: expeditionRepo.isPetOnExpedition,
    );

    // UseCase Modul B.
    final buyItemUseCase = BuyItemUseCase(
      shopRepository: shopRepo,
      inventoryRepository: inventoryRepo,
      walletRepository: walletRepo,
      clockRepository: clockRepo,
    );
    final sellItemUseCase = SellItemUseCase(
      inventoryRepository: inventoryRepo,
      walletRepository: walletRepo,
      clockRepository: clockRepo,
    );

    // UseCase Modul C.
    final startExpeditionUseCase = StartExpeditionUseCase(
      petRepository: petRepo,
      clockRepository: clockRepo,
      expeditionRepository: expeditionRepo,
    );
    final claimRewardUseCase = ClaimRewardUseCase(
      expeditionRepository: expeditionRepo,
      walletRepository: walletRepo,
      inventoryRepository: inventoryRepo,
      clockRepository: clockRepo,
    );

    // ViewModels.
    final petViewModel = PetViewModel(
      petRepository: petRepo,
      clockRepository: clockRepo,
      adoptPetUseCase: adoptPetUseCase,
      feedPetUseCase: feedPetUseCase,
      playPetUseCase: playPetUseCase,
      sleepPetUseCase: sleepPetUseCase,
      advanceTimeUseCase: advanceTimeUseCase,
      walletRepository: walletRepo,
      inventoryRepository: inventoryRepo,
      expeditionRepository: expeditionRepo,
      getBalance: () => walletRepo.balance,
      getItemCount: inventoryRepo.quantityOf,
      getExpeditionEndHour: expeditionRepo.activeEndHourFor,
    );

    final shopViewModel = ShopViewModel(
      shopRepository: shopRepo,
      inventoryRepository: inventoryRepo,
      walletRepository: walletRepo,
      clockRepository: clockRepo,
      buyItemUseCase: buyItemUseCase,
      sellItemUseCase: sellItemUseCase,
    );

    final walletViewModel = WalletViewModel(
      walletRepository: walletRepo,
      clockRepository: clockRepo,
    );

    final expeditionViewModel = ExpeditionViewModel(
      expeditionRepository: expeditionRepo,
      petRepository: petRepo,
      walletRepository: walletRepo,
      clockRepository: clockRepo,
      startExpeditionUseCase: startExpeditionUseCase,
      claimRewardUseCase: claimRewardUseCase,
    );

    final achievementViewModel = AchievementViewModel(
      achievementRepository: achievementRepo,
      achievementTracker: tracker,
      walletRepository: walletRepo,
      clockRepository: clockRepo,
    );

    return Dependencies._(
      petRepository: petRepo,
      clockRepository: clockRepo,
      walletRepository: walletRepo,
      inventoryRepository: inventoryRepo,
      shopRepository: shopRepo,
      expeditionRepository: expeditionRepo,
      achievementRepository: achievementRepo,
      achievementTracker: tracker,
      petViewModel: petViewModel,
      shopViewModel: shopViewModel,
      walletViewModel: walletViewModel,
      expeditionViewModel: expeditionViewModel,
      achievementViewModel: achievementViewModel,
    );
  }

  void dispose() {
    petViewModel.dispose();
    shopViewModel.dispose();
    walletViewModel.dispose();
    expeditionViewModel.dispose();
    achievementViewModel.dispose();
    achievementTracker.dispose();
  }
}
