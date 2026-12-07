import '../models/pet_model.dart';

abstract class PetRepository {
  Future<Pet?> getPet();
  Future<void> savePet(Pet pet);
  Future<void> deletePet();
}