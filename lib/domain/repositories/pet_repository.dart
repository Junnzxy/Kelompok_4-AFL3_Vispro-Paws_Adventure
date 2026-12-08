import 'package:flutter/foundation.dart';
import '../models/pet_model.dart';

abstract class PetRepository extends ChangeNotifier {
  List<Pet> get pets;

  String? get selectedPetId;

  Pet? get selectedPet;

  Future<void> savePets(List<Pet> pets);

  Future<void> saveSelectedPetId(String? petId);

  String? get lastPlayedPetId => null;

  int get playStreakCount => 0;

  Future<void> savePlayStreak({
    required String? petId,
    required int count,
  }) async {}
}
