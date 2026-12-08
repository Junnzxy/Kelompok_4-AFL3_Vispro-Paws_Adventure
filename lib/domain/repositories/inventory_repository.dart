import 'package:flutter/foundation.dart';

import '../models/inventory_entry.dart';
import '../models/item.dart';
import '../result.dart';

abstract class InventoryRepository extends ChangeNotifier {
  List<InventoryEntry> get entries;
  int get totalCount;
  int get capacity;
  int quantityOf(String itemId);
  bool canAdd(int quantity);
  Result<void> addItem(Item item, int quantity);
  Result<Item> removeOne(String itemId);
}
