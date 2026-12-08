import 'package:flutter/foundation.dart';

import '../../domain/repositories/game_clock_repository.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../../domain/models/transaction.dart';
import '../../domain/rules.dart';

/// ViewModel layar Dompet (UI-04).
class WalletViewModel extends ChangeNotifier {
  WalletViewModel({
    required WalletRepository walletRepository,
    required GameClockRepository clockRepository,
  })  : _wallet = walletRepository,
        _clock = clockRepository {
    _wallet.addListener(notifyListeners);
    _clock.addListener(notifyListeners);
  }

  final WalletRepository _wallet;
  final GameClockRepository _clock;

  int get balance => _wallet.balance;
  int get currentHour => _clock.currentHour;

  /// 20 transaksi terbaru, yang paling baru di atas (FR-TKO-05).
  List<Transaction> get recentTransactions => _wallet.transactions.reversed
      .take(Rules.walletRecentLimit)
      .toList(growable: false);

  @override
  void dispose() {
    _wallet.removeListener(notifyListeners);
    _clock.removeListener(notifyListeners);
    super.dispose();
  }
}
