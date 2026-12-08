import 'dart:async';

import '../../domain/messages.dart';
import '../../domain/models/inventory_entry.dart';
import '../../domain/models/item.dart';
import '../../domain/result.dart';
import '../../domain/rules.dart';
import '../services/storage_service.dart';
import '../../domain/repositories/inventory_repository.dart';

class InventoryRepositoryImpl extends InventoryRepository {
  InventoryRepositoryImpl(this._storage) {
    _load();
  }

  static const String _storageKey = 'inventory_entries';

  final StorageService _storage;
  final List<InventoryEntry> _entries = [];

  @override
  List<InventoryEntry> get entries => List.unmodifiable(_entries);

  @override
  int get totalCount => _entries.fold(0, (sum, e) => sum + e.quantity);

  @override
  int get capacity => Rules.inventoryCapacity;

  @override
  int quantityOf(String itemId) {
    final index = _indexOf(itemId);
    return index == -1 ? 0 : _entries[index].quantity;
  }

  @override
  bool canAdd(int quantity) => totalCount + quantity <= capacity;

  @override
  Result<void> addItem(Item item, int quantity) {
    if (!canAdd(quantity)) {
      return const Result.err(Messages.bagFull);
    }
    final index = _indexOf(item.id);
    if (index == -1) {
      _entries.add(InventoryEntry(item: item, quantity: quantity));
    } else {
      final entry = _entries[index];
      _entries[index] = entry.copyWith(quantity: entry.quantity + quantity);
    }
    _saveAndNotify();
    return const Result.ok(null);
  }

  @override
  Result<Item> removeOne(String itemId) {
    final index = _indexOf(itemId);
    if (index == -1) {
      return const Result.err(Messages.itemOut);
    }
    final entry = _entries[index];
    if (entry.quantity <= 1) {
      _entries.removeAt(index);
    } else {
      _entries[index] = entry.copyWith(quantity: entry.quantity - 1);
    }
    _saveAndNotify();
    return Result.ok(entry.item);
  }

  int _indexOf(String itemId) => _entries.indexWhere((e) => e.item.id == itemId);

  void _load() {
    final json = _storage.readJson(_storageKey);
    if (json is List) {
      _entries.addAll(
        json.map((e) => InventoryEntry.fromJson(e as Map<String, dynamic>)),
      );
    } else {
      _entries.add(const InventoryEntry(
        item: Rules.initialBiskuit,
        quantity: Rules.initialBiskuitCount,
      ));
    }
  }

  void _saveAndNotify() {
    unawaited(
      _storage.writeJson(
        _storageKey,
        _entries.map((e) => e.toJson()).toList(),
      ),
    );
    notifyListeners();
  }
}
