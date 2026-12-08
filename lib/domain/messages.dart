abstract final class Messages {
  static const String shopUnavailable = 'Toko tidak bisa dibuka, coba lagi';

  static const String toyMax = 'Bola maksimal 1';
  static const String notEnoughCoins = 'Koin tidak cukup';
  static const String bagFull = 'Tas penuh';
  static const String shopBusy = 'Toko sedang sibuk, coba lagi';

  static const String itemOut = 'Barang habis';

  static String buyDescription(String itemName, int quantity) =>
      'Beli $itemName ×$quantity';
  static String sellDescription(String itemName) => 'Jual $itemName';
}
