import 'package:flutter/foundation.dart';

/// KONTRAK SEMENTARA — milik Modul A.
/// Modul B hanya butuh jam saat ini untuk mencatat transaksi
/// (FR-TKO-05: jam, jumlah, deskripsi). Isi lengkap kontrak ini
/// (advance, dll.) disepakati bersama Modul A di ADR kontrak antar-modul.
abstract class GameClockRepository extends ChangeNotifier {
  /// Jam simulasi saat ini (Jam 0 = awal permainan).
  int get currentHour;
}
