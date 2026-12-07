import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/pet_model.dart';
import '../../domain/repositories/pet_repositories.dart';

class PetRepositoryImpl implements PetRepository {
  static const String _petStorageKey = 'modul_a_pet_data';

  final SharedPreferences _prefs;

  PetRepositoryImpl(this._prefs);

  @override
  Future<Pet?> getPet() async {
    final rawJson = _prefs.getString(_petStorageKey);
    if (rawJson == null) return null;

    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    return _fromMap(map);
  }

  @override
  Future<void> savePet(Pet pet) async {
    final map = _toMap(pet);
    final rawJson = jsonEncode(map);
    await _prefs.setString(_petStorageKey, rawJson);
  }

  @override
  Future<void> deletePet() async {
    await _prefs.remove(_petStorageKey);
  }

  Map<String, dynamic> _toMap(Pet pet) {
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

  Pet _fromMap(Map<String, dynamic> map) {
    return Pet(
      id: map['id'] as String,
      name: map['name'] as String,
      hunger: map['hunger'] as int,
      happiness: map['happiness'] as int,
      energy: map['energy'] as int,
      age: map['age'] as int? ?? 0,
      cp: map['cp'] as int? ?? 0,
      sickHours: map['sickHours'] as int? ?? 0,
      remainingSleepHours: map['remainingSleepHours'] as int? ?? 0,
      lastVitaminDay: map['lastVitaminDay'] as int?,
    );
  }
}
