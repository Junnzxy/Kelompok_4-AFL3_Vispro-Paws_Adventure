import 'package:flutter/material.dart';

import '../../domain/models/transaction.dart';
import '../core/coin_hour_app_bar.dart';
import 'wallet_view_model.dart';

/// Layar Dompet (UI-04). Hanya kenal [WalletViewModel] (NFR-ARS-02).
class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key, required this.viewModel});

  final WalletViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final transactions = viewModel.recentTransactions;
        return Scaffold(
          appBar: CoinHourAppBar(
            title: 'Dompet',
            balance: viewModel.balance,
            hour: viewModel.currentHour,
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Text('Saldo'),
                    Text(
                      '${viewModel.balance} koin',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: transactions.isEmpty
                    ? const Center(child: Text('Belum ada transaksi'))
                    : ListView.separated(
                        itemCount: transactions.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) =>
                            _TransactionTile(transaction: transactions[index]),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.transaction});

  final Transaction transaction;

  @override
  Widget build(BuildContext context) {
    final amount = transaction.amount;
    final isIncome = amount >= 0;
    return ListTile(
      leading: Text('Jam ${transaction.hour}'),
      title: Text(transaction.description),
      trailing: Text(
        isIncome ? '+$amount' : '−${amount.abs()}',
        style: TextStyle(
          color: isIncome ? Colors.green : Colors.red,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
