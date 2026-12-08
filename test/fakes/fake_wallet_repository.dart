import 'package:paws_adventure/domain/repositories/wallet_repository.dart';
import 'package:paws_adventure/domain/messages.dart';
import 'package:paws_adventure/domain/models/transaction.dart';
import 'package:paws_adventure/domain/result.dart';
import 'package:paws_adventure/domain/rules.dart';

/// Wallet palsu di memori, mengimplementasikan abstract class (NFR-TST-01).
class FakeWalletRepository extends WalletRepository {
  /// [startBalance] memudahkan test mengatur saldo awal: selisihnya
  /// terhadap koin awal dicatat sebagai satu transaksi "Setup".
  FakeWalletRepository({int startBalance = Rules.startingCoins}) {
    final diff = startBalance - Rules.startingCoins;
    if (diff != 0) {
      _transactions.add(Transaction(hour: 0, amount: diff, description: 'Setup'));
    }
  }

  final List<Transaction> _transactions = [];

  @override
  List<Transaction> get transactions => List.unmodifiable(_transactions);

  @override
  int get balance =>
      _transactions.fold(Rules.startingCoins, (sum, t) => sum + t.amount);

  @override
  Result<Transaction> addTransaction({
    required int hour,
    required int amount,
    required String description,
  }) {
    if (balance + amount < 0) return const Result.err(Messages.notEnoughCoins);
    final t = Transaction(hour: hour, amount: amount, description: description);
    _transactions.add(t);
    notifyListeners();
    return Result.ok(t);
  }
}
