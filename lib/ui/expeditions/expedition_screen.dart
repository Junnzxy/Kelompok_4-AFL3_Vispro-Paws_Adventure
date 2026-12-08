import 'package:flutter/material.dart';

import '../../domain/models/destination.dart';
import '../../domain/models/expedition.dart';
import '../../domain/models/pending_reward.dart';
import '../core/coin_hour_app_bar.dart';
import 'expedition_view_model.dart';

/// Layar Ekspedisi (UI-05). Hanya kenal [ExpeditionViewModel] (NFR-ARS-02).
class ExpeditionScreen extends StatefulWidget {
  const ExpeditionScreen({
    super.key,
    required this.viewModel,
    this.onOpenWallet,
  });

  final ExpeditionViewModel viewModel;
  final VoidCallback? onOpenWallet;

  @override
  State<ExpeditionScreen> createState() => _ExpeditionScreenState();
}

class _ExpeditionScreenState extends State<ExpeditionScreen> {
  ExpeditionViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.addListener(_showMessageIfAny);
    _vm.loadDestinationsIfNeeded();
  }

  @override
  void dispose() {
    _vm.removeListener(_showMessageIfAny);
    super.dispose();
  }

  void _showMessageIfAny() {
    final message = _vm.message;
    if (message == null || !mounted) return;
    _vm.clearMessage();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        return Scaffold(
          appBar: CoinHourAppBar(
            title: 'Ekspedisi',
            balance: _vm.balance,
            hour: _vm.currentHour,
            onCoinTap: widget.onOpenWallet,
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Pilih Peliharaan',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _buildPetSelector(),
              const SizedBox(height: 20),
              Text(
                'Destinasi',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              _buildDestinations(),
              const SizedBox(height: 24),
              Text(
                'Ekspedisi Berjalan',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              ..._buildActiveExpeditions(),
              const SizedBox(height: 24),
              Text(
                'Hadiah Menunggu',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              ..._buildPendingRewards(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPetSelector() {
    final pets = _vm.pets;
    if (pets.isEmpty) {
      return const Text('Belum ada peliharaan');
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final pet in pets)
          ChoiceChip(
            label: Text(pet.name),
            selected: pet.id == _vm.selectedPetId,
            onSelected: _vm.isDeparting ? null : (_) => _vm.selectPet(pet.id),
          ),
      ],
    );
  }

  Widget _buildDestinations() {
    if (_vm.isLoadingDestinations) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final error = _vm.destinationsError;
    if (error != null) {
      return Column(
        children: [
          Text(error, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _vm.loadDestinations,
            child: const Text('Retry'),
          ),
        ],
      );
    }
    return Column(
      children: [for (final d in _vm.destinations) _destinationCard(d)],
    );
  }

  Widget _destinationCard(Destination destination) {
    final disabled =
        _vm.isDeparting || _vm.isLoadingDestinations || _vm.selectedPetId == null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    destination.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${destination.hours} jam · Min: ${_vm.stageLabel(destination.minStage)}',
                  ),
                  Text(
                    'Energi min ${destination.minEnergy} (biaya ${destination.energyCost}) · '
                    '${destination.coinMin}–${destination.coinMax} koin',
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: disabled ? null : () => _vm.depart(destination),
              child: const Text('Depart'),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildActiveExpeditions() {
    final list = _vm.activeExpeditions;
    if (list.isEmpty) {
      return [const Text('Tidak ada ekspedisi berjalan')];
    }
    return [for (final exp in list) _activeExpeditionTile(exp)];
  }

  Widget _activeExpeditionTile(Expedition exp) {
    final remaining = _vm.remainingHours(exp);
    return Card(
      child: ListTile(
        leading: const Icon(Icons.explore),
        title: Text('${exp.petName} → ${exp.destinationName}'),
        subtitle: Text('Sisa $remaining jam (selesai Jam ${exp.endHour})'),
      ),
    );
  }

  List<Widget> _buildPendingRewards() {
    final list = _vm.pendingRewards;
    if (list.isEmpty) {
      return [const Text('Belum ada hadiah menunggu')];
    }
    return [for (final reward in list) _pendingRewardTile(reward)];
  }

  Widget _pendingRewardTile(PendingReward reward) {
    final claiming = _vm.isClaimingReward(reward.id);
    return Card(
      child: ListTile(
        leading: const Icon(Icons.card_giftcard),
        title: Text('${reward.petName} · ${reward.destinationName}'),
        subtitle: Text('Selesai Jam ${reward.completedHour}'),
        trailing: FilledButton(
          onPressed: claiming ? null : () => _vm.claim(reward),
          child: claiming
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Claim'),
        ),
      ),
    );
  }
}
