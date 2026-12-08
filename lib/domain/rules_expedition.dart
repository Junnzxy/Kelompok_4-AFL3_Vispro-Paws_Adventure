import 'models/achievement.dart';

/// Aturan tunggal Modul C: Ekspedisi & Pencapaian (NFR-ARS-10).
abstract final class ExpeditionRules {
  static const String sahabatPertamaId = 'sahabat_pertama';
  static const String dokterHewanId = 'dokter_hewan';
  static const String penjelajahId = 'penjelajah';
  static const String keluargaBesarId = 'keluarga_besar';
  static const String tumbuhDewasaId = 'tumbuh_dewasa';
  static const String juraganId = 'juragan';

  static const int explorerTargetClaims = 3;
  static const int bigFamilyTargetPets = 3;
  static const int tycoonTargetBalance = 300;

  static const List<Achievement> defaultAchievements = [
    Achievement(
      id: sahabatPertamaId,
      title: 'Sahabat Pertama',
      description: 'Memberi makan peliharaan untuk pertama kali',
      rewardCoins: 10,
    ),
    Achievement(
      id: dokterHewanId,
      title: 'Dokter Hewan',
      description: 'Menyembuhkan peliharaan yang sakit dengan Obat',
      rewardCoins: 15,
    ),
    Achievement(
      id: penjelajahId,
      title: 'Penjelajah',
      description: 'Berhasil mengklaim 3 hadiah ekspedisi',
      rewardCoins: 30,
    ),
    Achievement(
      id: keluargaBesarId,
      title: 'Keluarga Besar',
      description: 'Memiliki 3 peliharaan bersamaan',
      rewardCoins: 50,
    ),
    Achievement(
      id: tumbuhDewasaId,
      title: 'Tumbuh Dewasa',
      description: 'Peliharaan mencapai tahap Dewasa pertama kali',
      rewardCoins: 40,
    ),
    Achievement(
      id: juraganId,
      title: 'Juragan',
      description: 'Saldo koin mencapai 300 atau lebih',
      rewardCoins: 20,
    ),
  ];
}
