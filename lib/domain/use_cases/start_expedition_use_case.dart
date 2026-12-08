import '../messages.dart';
import '../models/destination.dart';
import '../models/expedition.dart';
import '../models/pet_model.dart';
import '../repositories/expedition_repository.dart';
import '../repositories/game_clock_repository.dart';
import '../repositories/pet_repository.dart';
import '../result.dart';

/// Memulai ekspedisi tanpa memanggil server (FR-EKS-02, FR-EKS-03).
class StartExpeditionUseCase {
  StartExpeditionUseCase({
    required PetRepository petRepository,
    required GameClockRepository clockRepository,
    required ExpeditionRepository expeditionRepository,
    String Function()? generateExpeditionId,
  })  : _pets = petRepository,
        _clock = clockRepository,
        _expeditions = expeditionRepository,
        _nextId = generateExpeditionId;

  final PetRepository _pets;
  final GameClockRepository _clock;
  final ExpeditionRepository _expeditions;
  final String Function()? _nextId;

  Future<Result<Expedition>> execute({
    required String petId,
    required Destination destination,
  }) async {
    final pets = _pets.pets;
    final petIndex = pets.indexWhere((p) => p.id == petId);
    if (petIndex == -1) {
      return const Result.err(Messages.petNotFound);
    }
    final pet = pets[petIndex];

    // (1) Sedang berekspedisi / sedang tidur (TW-10).
    if (_expeditions.isPetOnExpedition(pet.id)) {
      return const Result.err(Messages.alreadyOnExpedition);
    }
    if (pet.isSleeping) {
      return const Result.err(Messages.petSleeping);
    }

    // (2) Syarat tahap pertumbuhan.
    if (pet.stage.index < destination.minStage.index) {
      return Result.err(
        destination.minStage == PetStage.adult
            ? Messages.needAdultStage
            : Messages.needTeenStage,
      );
    }

    // (3) Sakit atau Lapar ditolak.
    if (pet.status == PetStatus.sakit || pet.status == PetStatus.lapar) {
      return const Result.err(Messages.petMustBeHealthy);
    }

    // (4) Energi cukup.
    if (pet.energy < destination.minEnergy) {
      return const Result.err(Messages.notEnoughEnergy);
    }

    final updatedPets = List<Pet>.of(pets);
    updatedPets[petIndex] = pet.copyWith(
      energy: pet.energy - destination.energyCost,
    );
    await _pets.savePets(updatedPets);

    final startHour = _clock.currentHour;
    final expedition = Expedition(
      id: _nextId?.call() ??
          'exp_${DateTime.now().microsecondsSinceEpoch}_${pet.id}',
      petId: pet.id,
      petName: pet.name,
      destinationId: destination.id,
      destinationName: destination.name,
      startHour: startHour,
      endHour: startHour + destination.hours,
    );
    await _expeditions.addExpedition(expedition);

    return Result.ok(expedition);
  }
}
