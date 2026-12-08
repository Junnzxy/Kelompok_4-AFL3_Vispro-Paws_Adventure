import 'package:flutter_test/flutter_test.dart';
import 'package:paws_adventure/ui/wallet/wallet_view_model.dart';

import '../fakes/fake_game_clock_repository.dart';
import '../fakes/fake_wallet_repository.dart';

void main() {
  test('TC-23: saldo = 100 + jumlah transaksi; maks 20 terbaru di atas', () {
    final wallet = FakeWalletRepository();
    final viewModel = WalletViewModel(
      walletRepository: wallet,
      clockRepository: FakeGameClockRepository(),
    );

    for (var i = 1; i <= 25; i++) {
      wallet.addTransaction(hour: i, amount: i.isEven ? 4 : -2, description: 'T$i');
    }
    final sum = wallet.transactions.fold(0, (s, t) => s + t.amount);

    expect(viewModel.balance, 100 + sum);
    expect(viewModel.recentTransactions, hasLength(20));
    expect(viewModel.recentTransactions.first.description, 'T25');
    expect(viewModel.recentTransactions.last.description, 'T6');
  });
}
