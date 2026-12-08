import 'models/item.dart';

/// Semua angka aturan didefinisikan sekali di sini (NFR-ARS-10).
/// Bagian di bawah adalah aturan Modul B (Toko & Dompet).
/// Modul A dan C menambahkan aturan mereka di file yang sama.
abstract final class Rules {
  // --- Modul B: Dompet (FR-TKO-05..07) ---
  /// Koin awal; saldo = startingCoins + jumlah semua transaksi (FR-TKO-06).
  static const int startingCoins = 100;

  /// Jumlah transaksi terbaru yang ditampilkan di layar Dompet (UI-04).
  static const int walletRecentLimit = 20;

  // --- Modul B: Toko & Inventori (FR-TKO-02..04) ---
  /// Kapasitas tas, Bola ikut dihitung (FR-TKO-02).
  static const int inventoryCapacity = 10;

  /// Jumlah beli minimal dan maksimal sekali transaksi (FR-TKO-03).
  static const int minBuyQuantity = 1;
  static const int maxBuyQuantity = 5;

  /// Maksimal Bola (mainan) yang boleh dimiliki (FR-TKO-03).
  static const int maxToyOwned = 1;

  /// Harga jual = harga beli x 50%, dibulatkan ke bawah (FR-TKO-04).
  static const int sellPricePercent = 50;

  /// Inventori awal: 2 Biskuit (Bagian 3.3, state awal S0).
  static const Item initialBiskuit = Item(
    id: 'biskuit',
    name: 'Biskuit',
    price: 10,
    type: ItemType.food,
    hunger: 15,
  );
  static const int initialBiskuitCount = 2;

  /// Harga jual satu barang (FR-TKO-04).
  static int sellPriceOf(Item item) => item.price * sellPricePercent ~/ 100;
}
