import 'package:paws_adventure/domain/models/pet_model.dart';
import 'package:paws_adventure/domain/repositories/pet_repository.dart';

/// Repository pet palsu di memori untuk unit test (NFR-TST-01).
class FakePetRepository extends PetRepository {
  FakePetRepository([
    List<Pet> initial = const [],
    String? selectedPetId,
  ])  : _pets = List.of(initial),
        _selectedPetId = selectedPetId;

  List<Pet> _pets;
  String? _selectedPetId;
  String? _lastPlayedPetId;
  int _playStreakCount = 0;

  @override
  List<Pet> get pets => List.unmodifiable(_pets);

  @override
  String? get selectedPetId => _selectedPetId;

  @override
  String? get lastPlayedPetId => _lastPlayedPetId;

  @override
  int get playStreakCount => _playStreakCount;

  @override
  Future<void> savePlayStreak({
    required String? petId,
    required int count,
  }) async {
    _lastPlayedPetId = petId;
    _playStreakCount = count;
  }

  @override
  Pet? get selectedPet {
    if (_pets.isEmpty) return null;
    if (_selectedPetId != null) {
      for (final pet in _pets) {
        if (pet.id == _selectedPetId) return pet;
      }
    }
    return _pets.first;
  }

  @override
  Future<void> savePets(List<Pet> pets) async {
    _pets = List.of(pets);
    if (_selectedPetId != null && !_pets.any((p) => p.id == _selectedPetId)) {
      _selectedPetId = _pets.isEmpty ? null : _pets.first.id;
    }
    notifyListeners();
  }

  @override
  Future<void> saveSelectedPetId(String? petId) async {
    _selectedPetId = petId;
    notifyListeners();
  }
}
