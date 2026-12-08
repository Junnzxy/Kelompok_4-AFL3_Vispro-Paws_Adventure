import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/pet_model.dart';
import '../../domain/repositories/pet_repository.dart';
import '../../domain/rules_pet.dart';

class PetRepositoryImpl extends PetRepository {
  static const String _storageKey = 'modul_a_pets_state';

  final SharedPreferences _prefs;
  List<Pet> _pets = [];
  String? _selectedPetId;
  String? _lastPlayedPetId;
  int _playStreakCount = 0;

  PetRepositoryImpl(this._prefs) {
    _loadInitial();
  }

  void _loadInitial() {
    final rawJson = _prefs.getString(_storageKey);
    if (rawJson == null) return;

    final decoded = jsonDecode(rawJson);
    if (decoded is! Map) return;

    final map = Map<String, dynamic>.from(decoded);
    final rawPets = map['pets'];
    if (rawPets is List) {
      _pets = rawPets
          .whereType<Map>()
          .map((item) => _fromMap(Map<String, dynamic>.from(item)))
          .toList();
    }
    _selectedPetId = map['selectedPetId'] as String?;
    _lastPlayedPetId = map['lastPlayedPetId'] as String?;
    _playStreakCount = map['playStreakCount'] as int? ?? 0;
  }

  @override
  List<Pet> get pets => List<Pet>.unmodifiable(_pets);

  @override
  String? get selectedPetId => _selectedPetId;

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
    _pets = List<Pet>.of(pets);
    if (_selectedPetId != null && !_pets.any((p) => p.id == _selectedPetId)) {
      _selectedPetId = _pets.isEmpty ? null : _pets.first.id;
    }
    notifyListeners();
    await _persist();
  }

  @override
  Future<void> saveSelectedPetId(String? petId) async {
    _selectedPetId = petId;
    notifyListeners();
    await _persist();
  }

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
    await _persist();
  }

  Future<void> _persist() {
    return _prefs.setString(
      _storageKey,
      jsonEncode({
        'pets': _pets.map(_toMap).toList(),
        'selectedPetId': _selectedPetId,
        'lastPlayedPetId': _lastPlayedPetId,
        'playStreakCount': _playStreakCount,
      }),
    );
  }

  static Map<String, dynamic> _toMap(Pet pet) {
    return {
      'id': pet.id,
      'name': pet.name,
      'hunger': pet.hunger,
      'happiness': pet.happiness,
      'energy': pet.energy,
      'age': pet.age,
      'cp': pet.cp,
      'sickHours': pet.sickHours,
      'remainingSleepHours': pet.remainingSleepHours,
      'lastVitaminDay': pet.lastVitaminDay,
    };
  }

  static Pet _fromMap(Map<String, dynamic> map) {
    return Pet(
      id: map['id'] as String,
      name: map['name'] as String,
      hunger: map['hunger'] as int,
      happiness: map['happiness'] as int,
      energy: map['energy'] as int,
      age: map['age'] as int? ?? PetRules.initialAge,
      cp: map['cp'] as int? ?? PetRules.initialCp,
      sickHours: map['sickHours'] as int? ?? 0,
      remainingSleepHours: map['remainingSleepHours'] as int? ?? 0,
      lastVitaminDay: map['lastVitaminDay'] as int?,
    );
  }
}
