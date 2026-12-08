/// Pesan dalam aplikasi, persis seperti di SRS.
/// Bagian di bawah adalah pesan Modul B (Toko & Dompet).
abstract final class Messages {
  // FR-TKO-01
  static const String shopUnavailable = 'Toko tidak bisa dibuka, coba lagi';

  // FR-TKO-03
  static const String toyMax = 'Bola maksimal 1';
  static const String notEnoughCoins = 'Koin tidak cukup';
  static const String bagFull = 'Tas penuh';
  static const String shopBusy = 'Toko sedang sibuk, coba lagi';

  // FR-PET-05 (1): barang tidak ada di inventori.
  static const String itemOut = 'Barang habis';

  // Deskripsi transaksi (FR-TKO-03, FR-TKO-04).
  static String buyDescription(String itemName, int quantity) =>
      'Beli $itemName ×$quantity';
  static String sellDescription(String itemName) => 'Jual $itemName';
}
