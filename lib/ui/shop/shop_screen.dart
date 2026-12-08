import 'package:flutter/material.dart';

import '../../domain/models/inventory_entry.dart';
import '../../domain/models/item.dart';
import '../core/coin_hour_app_bar.dart';
import 'shop_view_model.dart';

/// Layar Toko (UI-03). Hanya kenal [ShopViewModel] (NFR-ARS-02).
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.viewModel, this.onOpenWallet});

  final ShopViewModel viewModel;
  final VoidCallback? onOpenWallet;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  ShopViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.addListener(_showMessageIfAny);
    _vm.loadCatalogIfNeeded();
  }

  @override
  void dispose() {
    _vm.removeListener(_showMessageIfAny);
    super.dispose();
  }

  /// Setiap penolakan ditampilkan sebagai SnackBar (Bagian 3.1).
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
            title: 'Toko',
            balance: _vm.balance,
            hour: _vm.currentHour,
            onCoinTap: widget.onOpenWallet,
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Katalog', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              _buildCatalog(),
              const SizedBox(height: 24),
              Text(
                'Inventori ${_vm.inventoryCount}/${_vm.inventoryCapacity}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              ..._buildInventory(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCatalog() {
    if (_vm.isLoadingCatalog) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final error = _vm.catalogError;
    if (error != null) {
      return Column(
        children: [
          Text(error, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _vm.loadCatalog,
            child: const Text('Coba Lagi'),
          ),
        ],
      );
    }
    return Column(children: [for (final item in _vm.catalog) _catalogTile(item)]);
  }

  Widget _catalogTile(Item item) {
    final quantity = _vm.quantityFor(item.id);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('${item.price} koin · ${_vm.effectOf(item)}'),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.remove),
              onPressed: _vm.isBuying || quantity <= _vm.minQuantity
                  ? null
                  : () => _vm.setQuantity(item.id, quantity - 1),
            ),
            Text('$quantity'),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: _vm.isBuying || quantity >= _vm.maxQuantity
                  ? null
                  : () => _vm.setQuantity(item.id, quantity + 1),
            ),
            FilledButton(
              // FR-TKO-08 / NFR-UX-01: tombol nonaktif selama membeli.
              onPressed: _vm.isBuying ? null : () => _vm.buy(item),
              child: _vm.isBuying
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Beli'),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildInventory() {
    final entries = _vm.inventory;
    if (entries.isEmpty) {
      return [const Text('Tas kosong')];
    }
    return [for (final entry in entries) _inventoryTile(entry)];
  }

  Widget _inventoryTile(InventoryEntry entry) {
    return ListTile(
      title: Text('${entry.item.name} ×${entry.quantity}'),
      subtitle: Text('Jual: ${_vm.sellPriceOf(entry.item)} koin'),
      trailing: OutlinedButton(
        onPressed: () => _vm.sell(entry.item.id),
        child: const Text('Jual'),
      ),
    );
  }
}
