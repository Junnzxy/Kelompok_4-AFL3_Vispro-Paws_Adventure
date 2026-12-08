import 'package:flutter/material.dart';

import '../dependencies.dart';
import '../ui/achievements/achievement_screen.dart';
import '../ui/expeditions/expedition_screen.dart';
import '../ui/pets/pet_screen.dart';
import '../ui/shop/shop_screen.dart';
import '../ui/wallet/wallet_screen.dart';

/// Navigasi utama aplikasi: layar adopsi pet pertama (UI-01) dan
/// bottom navigation 4 tab (Pets, Shop, Expeditions, Achievements) + Wallet.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.dependencies});

  final Dependencies dependencies;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  void _openWallet() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WalletScreen(
          viewModel: widget.dependencies.walletViewModel,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final petVm = widget.dependencies.petViewModel;
    return ListenableBuilder(
      listenable: petVm,
      builder: (context, _) {
        if (petVm.needsFirstPet) {
          return PetScreen(
            viewModel: petVm,
            onOpenWallet: _openWallet,
          );
        }

        final pages = [
          PetScreen(
            viewModel: widget.dependencies.petViewModel,
            onOpenWallet: _openWallet,
          ),
          ShopScreen(
            viewModel: widget.dependencies.shopViewModel,
            onOpenWallet: _openWallet,
          ),
          ExpeditionScreen(
            viewModel: widget.dependencies.expeditionViewModel,
            onOpenWallet: _openWallet,
          ),
          AchievementScreen(
            viewModel: widget.dependencies.achievementViewModel,
            onOpenWallet: _openWallet,
          ),
        ];

        return Scaffold(
          body: pages[_selectedIndex],
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.pets),
                label: 'Pets',
              ),
              NavigationDestination(
                icon: Icon(Icons.store),
                label: 'Shop',
              ),
              NavigationDestination(
                icon: Icon(Icons.explore),
                label: 'Expeditions',
              ),
              NavigationDestination(
                icon: Icon(Icons.emoji_events),
                label: 'Achievements',
              ),
            ],
          ),
        );
      },
    );
  }
}
