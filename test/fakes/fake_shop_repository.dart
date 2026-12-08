import 'package:paws_adventure/domain/repositories/shop_repository.dart';
import 'package:paws_adventure/domain/messages.dart';
import 'package:paws_adventure/domain/models/item.dart';
import 'package:paws_adventure/domain/result.dart';

import 'test_items.dart';

/// Toko palsu: bisa diatur gagal/berhasil dan menghitung jumlah panggilan
/// ke server, untuk menguji FR-TKO-03 dan FR-TKO-08.
class FakeShopRepository implements ShopRepository {
  FakeShopRepository({
    this.failCatalog = false,
    this.failPurchase = false,
    this.delay = Duration.zero,
  });

  bool failCatalog;
  bool failPurchase;
  Duration delay;

  int fetchCatalogCalls = 0;
  int purchaseCalls = 0;

  @override
  Future<Result<List<Item>>> fetchCatalog() async {
    fetchCatalogCalls++;
    await Future<void>.delayed(delay);
    if (failCatalog) return const Result.err(Messages.shopUnavailable);
    return const Result.ok([biskuit, ikan, obat, vitamin, bola]);
  }

  @override
  Future<Result<void>> purchase(String itemId, int quantity) async {
    purchaseCalls++;
    await Future<void>.delayed(delay);
    if (failPurchase) return const Result.err(Messages.shopBusy);
    return const Result.ok(null);
  }
}
