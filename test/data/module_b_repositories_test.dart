import 'package:flutter_test/flutter_test.dart';
import 'package:paws_adventure/data/repositories/inventory_repository_impl.dart';
import 'package:paws_adventure/data/repositories/wallet_repository_impl.dart';
import 'package:paws_adventure/data/services/storage_service.dart';
import 'package:paws_adventure/domain/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/test_items.dart';

void main() {
  Future<StorageService> freshStorage() async {
    SharedPreferences.setMockInitialValues({});
    return StorageService.create();
  }

  group('WalletRepositoryImpl', () {
    test('FR-TKO-07: potongan yang membuat saldo negatif ditolak', () async {
      final wallet = WalletRepositoryImpl(await freshStorage());

      final result =
          wallet.addTransaction(hour: 0, amount: -101, description: 'Mahal');

      expect((result as Err).message, 'Koin tidak cukup');
      expect(wallet.balance, 100);
      expect(wallet.transactions, isEmpty);
    });

    test('NFR-DAT-01: transaksi tersimpan dan dimuat ulang', () async {
      final storage = await freshStorage();
      WalletRepositoryImpl(storage)
          .addTransaction(hour: 3, amount: -30, description: 'Beli Biskuit ×3');
      await Future<void>.delayed(Duration.zero);

      final reopened = WalletRepositoryImpl(storage);

      expect(reopened.balance, 70);
      expect(reopened.transactions.single.hour, 3);
    });
  });

  group('InventoryRepositoryImpl', () {
    test('S0: inventori awal berisi 2 Biskuit', () async {
      final inventory = InventoryRepositoryImpl(await freshStorage());

      expect(inventory.quantityOf('biskuit'), 2);
      expect(inventory.totalCount, 2);
    });

    test('NFR-DAT-01: isi inventori tersimpan dan dimuat ulang', () async {
      final storage = await freshStorage();
      final inventory = InventoryRepositoryImpl(storage);
      inventory.addItem(ikan, 3);
      inventory.removeOne('biskuit');
      inventory.removeOne('biskuit');
      await Future<void>.delayed(Duration.zero);

      final reopened = InventoryRepositoryImpl(storage);

      expect(reopened.quantityOf('ikan'), 3);
      expect(reopened.quantityOf('biskuit'), 0);
      expect(reopened.entries, hasLength(1));
    });
  });
}
