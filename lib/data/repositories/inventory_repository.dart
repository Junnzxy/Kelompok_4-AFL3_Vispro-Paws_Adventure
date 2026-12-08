import 'package:flutter/foundation.dart';

import '../../domain/models/inventory_entry.dart';
import '../../domain/models/item.dart';
import '../../domain/result.dart';

/// Kontrak antar-modul untuk inventori (NFR-ARS-06, NFR-ARS-07).
/// Modul A memakainya saat Feed (cek & kurangi barang), Modul C saat
/// menerima hadiah barang dari ekspedisi.
abstract class InventoryRepository extends ChangeNotifier {
  /// Isi inventori, satu baris per jenis barang.
  List<InventoryEntry> get entries;

  /// Total barang di tas, Bola ikut dihitung (FR-TKO-02).
  int get totalCount;

  /// Kapasitas tas (FR-TKO-02).
  int get capacity;

  /// Jumlah barang dengan [itemId] yang dimiliki (0 jika tidak ada).
  int quantityOf(String itemId);

  /// True jika [quantity] barang masih muat di tas.
  bool canAdd(int quantity);

  /// Menambah barang. Ditolak dengan "Tas penuh" jika melebihi kapasitas.
  Result<void> addItem(Item item, int quantity);

  /// Mengurangi satu barang. Ditolak dengan "Barang habis" jika tidak ada.
  /// Mengembalikan data barang yang dikurangi.
  Result<Item> removeOne(String itemId);
}
