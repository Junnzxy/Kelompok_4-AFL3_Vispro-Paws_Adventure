import '../models/item.dart';
import '../result.dart';

abstract class ShopRepository {
  Future<Result<List<Item>>> fetchCatalog();
  Future<Result<void>> purchase(String itemId, int quantity);
}
