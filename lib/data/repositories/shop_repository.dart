import '../../domain/models/item.dart';
import '../../domain/result.dart';

/// Kontrak repository toko. Hanya dipakai di dalam Modul B.
abstract class ShopRepository {
  /// Mengambil katalog dari server (FR-TKO-01).
  /// Gagal: "Toko tidak bisa dibuka, coba lagi".
  Future<Result<List<Item>>> fetchCatalog();

  /// Mengirim pembelian ke server (FR-TKO-03 langkah 4).
  /// Gagal: "Toko sedang sibuk, coba lagi".
  Future<Result<void>> purchase(String itemId, int quantity);
}
