import 'dart:async';

import '../../domain/messages.dart';
import '../../domain/models/transaction.dart';
import '../../domain/result.dart';
import '../../domain/rules.dart';
import '../services/storage_service.dart';
import 'wallet_repository.dart';

/// Implementasi [WalletRepository] yang disimpan lewat [StorageService].
///
/// Keputusan FR-TKO-06: saldo TIDAK disimpan sebagai field, tetapi
/// dihitung dari riwayat transaksi, sehingga saldo selalu sama dengan
/// 100 + jumlah semua transaksi.
class WalletRepositoryImpl extends WalletRepository {
  WalletRepositoryImpl(this._storage) {
    _load();
  }

  static const String _storageKey = 'wallet_transactions';

  final StorageService _storage;
  final List<Transaction> _transactions = [];

  @override
  List<Transaction> get transactions => List.unmodifiable(_transactions);

  @override
  int get balance => _transactions.fold(
        Rules.startingCoins,
        (sum, transaction) => sum + transaction.amount,
      );

  @override
  Result<Transaction> addTransaction({
    required int hour,
    required int amount,
    required String description,
  }) {
    if (balance + amount < 0) {
      return const Result.err(Messages.notEnoughCoins);
    }
    final transaction = Transaction(
      hour: hour,
      amount: amount,
      description: description,
    );
    _transactions.add(transaction);
    _save();
    notifyListeners();
    return Result.ok(transaction);
  }

  void _load() {
    final json = _storage.readJson(_storageKey);
    if (json is! List) return;
    _transactions.addAll(
      json.map((e) => Transaction.fromJson(e as Map<String, dynamic>)),
    );
  }

  void _save() {
    unawaited(
      _storage.writeJson(
        _storageKey,
        _transactions.map((t) => t.toJson()).toList(),
      ),
    );
  }
}
