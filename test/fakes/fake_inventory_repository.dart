import 'package:paws_adventure/domain/repositories/inventory_repository.dart';
import 'package:paws_adventure/domain/messages.dart';
import 'package:paws_adventure/domain/models/inventory_entry.dart';
import 'package:paws_adventure/domain/models/item.dart';
import 'package:paws_adventure/domain/result.dart';
import 'package:paws_adventure/domain/rules.dart';

/// Inventori palsu di memori (NFR-TST-01).
class FakeInventoryRepository extends InventoryRepository {
  FakeInventoryRepository([List<InventoryEntry> initial = const []]) {
    _entries.addAll(initial);
  }

  final List<InventoryEntry> _entries = [];

  @override
  List<InventoryEntry> get entries => List.unmodifiable(_entries);

  @override
  int get totalCount => _entries.fold(0, (sum, e) => sum + e.quantity);

  @override
  int get capacity => Rules.inventoryCapacity;

  @override
  int quantityOf(String itemId) {
    for (final e in _entries) {
      if (e.item.id == itemId) return e.quantity;
    }
    return 0;
  }

  @override
  bool canAdd(int quantity) => totalCount + quantity <= capacity;

  @override
  Result<void> addItem(Item item, int quantity) {
    if (!canAdd(quantity)) return const Result.err(Messages.bagFull);
    final i = _entries.indexWhere((e) => e.item.id == item.id);
    if (i == -1) {
      _entries.add(InventoryEntry(item: item, quantity: quantity));
    } else {
      _entries[i] = _entries[i].copyWith(quantity: _entries[i].quantity + quantity);
    }
    notifyListeners();
    return const Result.ok(null);
  }

  @override
  Result<Item> removeOne(String itemId) {
    final i = _entries.indexWhere((e) => e.item.id == itemId);
    if (i == -1) return const Result.err(Messages.itemOut);
    final entry = _entries[i];
    if (entry.quantity <= 1) {
      _entries.removeAt(i);
    } else {
      _entries[i] = entry.copyWith(quantity: entry.quantity - 1);
    }
    notifyListeners();
    return Result.ok(entry.item);
  }
}
