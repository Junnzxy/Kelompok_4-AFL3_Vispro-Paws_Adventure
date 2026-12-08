import 'package:flutter/foundation.dart';

import '../../domain/models/transaction.dart';
import '../../domain/result.dart';

/// Kontrak antar-modul untuk koin dan transaksi (NFR-ARS-06, NFR-ARS-07).
/// Modul A (Main, Adopsi, Uang saku) dan C (Hadiah, Pencapaian) hanya
/// bergantung pada abstract class ini, bukan pada implementasinya.
///
/// Turunan [ChangeNotifier] agar setiap layar ikut ter-update otomatis
/// saat ada transaksi baru.
abstract class WalletRepository extends ChangeNotifier {
  /// Semua transaksi, urut dari yang paling lama.
  List<Transaction> get transactions;

  /// Saldo = koin awal + jumlah semua transaksi (FR-TKO-06).
  int get balance;

  /// Mencatat satu perubahan koin (FR-TKO-05).
  /// Ditolak dengan "Koin tidak cukup" jika saldo akan menjadi negatif
  /// (FR-TKO-07).
  Result<Transaction> addTransaction({
    required int hour,
    required int amount,
    required String description,
  });
}
