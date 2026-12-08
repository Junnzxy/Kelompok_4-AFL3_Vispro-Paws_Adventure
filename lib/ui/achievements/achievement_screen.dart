import 'package:flutter/material.dart';

import '../../domain/models/achievement.dart';
import '../core/coin_hour_app_bar.dart';
import 'achievement_view_model.dart';

/// Layar Pencapaian (UI-06). Hanya kenal [AchievementViewModel] (NFR-ARS-02).
class AchievementScreen extends StatelessWidget {
  const AchievementScreen({
    super.key,
    required this.viewModel,
    this.onOpenWallet,
  });

  final AchievementViewModel viewModel;
  final VoidCallback? onOpenWallet;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final items = viewModel.achievements;
        return Scaffold(
          appBar: CoinHourAppBar(
            title: 'Pencapaian',
            balance: viewModel.balance,
            hour: viewModel.currentHour,
            onCoinTap: onOpenWallet,
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Terbuka ${viewModel.unlockedCount}/${viewModel.totalCount}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              for (final achievement in items)
                _AchievementTile(achievement: achievement),
            ],
          ),
        );
      },
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.achievement});

  final Achievement achievement;

  @override
  Widget build(BuildContext context) {
    final unlocked = achievement.isUnlocked;
    return Card(
      child: ListTile(
        leading: Icon(
          unlocked ? Icons.emoji_events : Icons.lock_outline,
          color: unlocked ? Colors.amber.shade700 : Colors.grey,
        ),
        title: Text(
          achievement.title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: unlocked ? null : Colors.grey.shade700,
          ),
        ),
        subtitle: Text(
          unlocked
              ? '${achievement.description}\nTerbuka pada Jam ${achievement.unlockedHour}'
              : achievement.description,
        ),
        isThreeLine: unlocked,
        trailing: Chip(
          label: Text('+${achievement.rewardCoins}'),
          backgroundColor: unlocked ? Colors.amber.shade100 : null,
        ),
      ),
    );
  }
}
