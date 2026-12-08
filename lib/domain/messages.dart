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

  // Modul C: Ekspedisi & Pencapaian
  static const String expeditionUnavailable =
      'Ekspedisi tidak bisa dibuka, coba lagi';
  static const String claimRewardFailed = 'Gagal mengambil hadiah, coba lagi';

  static const String petNotFound = 'Peliharaan tidak ditemukan';
  static const String alreadyOnExpedition = 'Sedang berekspedisi';
  static const String petSleeping = 'Sedang tidur';
  static const String needTeenStage = 'Butuh tahap Remaja';
  static const String needAdultStage = 'Butuh tahap Dewasa';
  static const String petMustBeHealthy = 'Peliharaan harus sehat dulu';
  static const String notEnoughEnergy = 'Energi kurang';

  static String expeditionRewardDescription(String destinationName) =>
      'Hadiah ekspedisi $destinationName';
  static const String rewardBagFullDescription = 'Hadiah (tas penuh)';
  static String achievementDescription(String achievementName) =>
      'Pencapaian: $achievementName';
}
