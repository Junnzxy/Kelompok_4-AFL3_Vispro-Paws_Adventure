import '../../domain/messages.dart';
import '../../domain/models/item.dart';
import '../../domain/result.dart';
import '../services/shop_service.dart';
import '../../domain/repositories/shop_repository.dart';

class ShopRepositoryImpl implements ShopRepository {
  ShopRepositoryImpl(this._service);

  final ShopService _service;

  @override
  Future<Result<List<Item>>> fetchCatalog() async {
    try {
      final rawItems = await _service.fetchCatalog();
      return Result.ok(rawItems.map(_toItem).toList());
    } catch (_) {
      return const Result.err(Messages.shopUnavailable);
    }
  }

  @override
  Future<Result<void>> purchase(String itemId, int quantity) async {
    try {
      await _service.purchase(itemId, quantity);
      return const Result.ok(null);
    } catch (_) {
      return const Result.err(Messages.shopBusy);
    }
  }

  Item _toItem(Map<String, dynamic> raw) {
    return Item(
      id: raw['id'] as String,
      name: raw['name'] as String,
      price: raw['price'] as int,
      type: ItemType.values.byName(raw['type'] as String),
      hunger: raw['hunger'] as int?,
    );
  }
}
