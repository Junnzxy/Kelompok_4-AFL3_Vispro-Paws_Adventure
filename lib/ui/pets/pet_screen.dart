import 'package:flutter/material.dart';

import '../../domain/models/pet_model.dart';
import 'viewmodels/PetViewModel.dart';


class PetScreen extends StatefulWidget {
  const PetScreen({
    super.key,
    required this.viewModel,
    this.onOpenWallet,
  });

  final PetViewModel viewModel;
  final VoidCallback? onOpenWallet;

  @override
  State<PetScreen> createState() => _PetScreenState();
}

class _PetScreenState extends State<PetScreen> {
  final TextEditingController _firstNameController = TextEditingController();

  PetViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.addListener(_showMessageIfAny);
  }

  @override
  void dispose() {
    _vm.removeListener(_showMessageIfAny);
    _firstNameController.dispose();
    super.dispose();
  }

  void _showMessageIfAny() {
    final message = _vm.snackBarMessage;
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
          appBar: AppBar(
            title: const Text('Peliharaan'),
            actions: [
              ActionChip(
                avatar: const Icon(Icons.monetization_on, color: Colors.amber),
                label: Text('${_vm.balance}'),
                onPressed: widget.onOpenWallet,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Center(child: Text('Jam ${_vm.currentHour}')),
              ),
            ],
          ),
          body: _vm.needsFirstPet ? _buildFirstPetView() : _buildPetsView(),
        );
      },
    );
  }

  Widget _buildFirstPetView() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Adopsi Peliharaan Pertama',
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Masukkan nama peliharaan (1–12 karakter) untuk mulai bermain.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _firstNameController,
                maxLength: 12,
                decoration: const InputDecoration(
                  labelText: 'Nama peliharaan',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _vm.isBusy ? null : _submitFirstPet,
                child: const Text('Adopsi Gratis'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitFirstPet() async {
    final success = await _vm.adoptPet(_firstNameController.text);
    if (success) {
      _firstNameController.clear();
    }
  }

  Widget _buildPetsView() {
    final pet = _vm.selectedPet;
    if (pet == null) return const SizedBox.shrink();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in _vm.pets)
              ChoiceChip(
                label: Text(item.name),
                selected: item.id == pet.id,
                onSelected: _vm.isBusy ? null : (_) => _vm.selectPet(item.id),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _buildPetCard(pet),
        const SizedBox(height: 16),
        _buildActionButtons(),
      ],
    );
  }

  Widget _buildPetCard(Pet pet) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    pet.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Chip(
                  label: Text(_vm.statusLabel(pet)),
                  backgroundColor: _statusColor(pet.status),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Tahap: ${_vm.stageLabel(pet)} · Umur: ${pet.age} jam · CP: ${pet.cp}',
            ),
            const SizedBox(height: 4),
            Text('Aktivitas: ${_vm.activityLabel(pet)}'),
            const SizedBox(height: 16),
            _StatBar(label: 'Lapar', value: pet.hunger),
            const SizedBox(height: 8),
            _StatBar(label: 'Senang', value: pet.happiness),
            const SizedBox(height: 8),
            _StatBar(label: 'Energi', value: pet.energy),
          ],
        ),
      ),
    );
  }

  Color? _statusColor(PetStatus status) {
    switch (status) {
      case PetStatus.sakit:
        return Colors.red.shade100;
      case PetStatus.lapar:
        return Colors.orange.shade100;
      case PetStatus.lelah:
        return Colors.amber.shade100;
      case PetStatus.sehat:
        return Colors.green.shade100;
    }
  }

  Widget _buildActionButtons() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton(
          onPressed: _vm.isBusy ? null : _openFeedSheet,
          child: const Text('Beri Makan'),
        ),
        FilledButton.tonal(
          onPressed: _vm.isBusy ? null : _vm.playWithSelectedPet,
          child: const Text('Main'),
        ),
        FilledButton.tonal(
          onPressed: _vm.isBusy ? null : _vm.sleepSelectedPet,
          child: const Text('Tidur'),
        ),
        OutlinedButton(
          onPressed: _vm.isBusy ? null : _vm.skipOneHour,
          child: const Text('Lewati 1 Jam'),
        ),
        OutlinedButton(
          onPressed: _vm.isBusy ? null : _openAdoptDialog,
          child: const Text('Adopsi'),
        ),
      ],
    );
  }

  Future<void> _openFeedSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final options = _vm.feedOptions;
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Pilih Item dari Inventori',
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final option in options)
                ListTile(
                  title: Text('${option.name} (${option.stock})'),
                  subtitle: Text(option.effect),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _vm.feedSelectedPet(option.itemId);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openAdoptDialog() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _AdoptPetDialog(),
    );
    if (name == null || name.isEmpty) return;
    await _vm.adoptPet(name);
  }
}

class _StatBar extends StatelessWidget {
  const _StatBar({
    required this.label,
    required this.value,
  });

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label),
            Text('$value/100'),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(value: value / 100),
      ],
    );
  }
}

class _AdoptPetDialog extends StatefulWidget {
  const _AdoptPetDialog();

  @override
  State<_AdoptPetDialog> createState() => _AdoptPetDialogState();
}

class _AdoptPetDialogState extends State<_AdoptPetDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Adopsi Peliharaan Baru'),
      content: TextField(
        controller: _controller,
        maxLength: 12,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Nama peliharaan',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Adopsi'),
        ),
      ],
    );
  }
}
