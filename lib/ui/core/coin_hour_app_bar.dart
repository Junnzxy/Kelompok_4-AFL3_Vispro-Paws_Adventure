import 'package:flutter/material.dart';

/// App bar bersama: judul, chip koin, dan "Jam n" (Bagian 3.1).
/// Widget ini tidak kenal ViewModel; nilainya dikirim oleh layar
/// yang memakainya, sehingga View tetap hanya kenal satu ViewModel.
class CoinHourAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CoinHourAppBar({
    super.key,
    required this.title,
    required this.balance,
    required this.hour,
    this.onCoinTap,
  });

  final String title;
  final int balance;
  final int hour;

  /// Tap chip koin membuka layar Dompet; null jika sudah di Dompet.
  final VoidCallback? onCoinTap;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      actions: [
        ActionChip(
          avatar: const Icon(Icons.monetization_on, color: Colors.amber),
          label: Text('$balance'),
          onPressed: onCoinTap,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Center(child: Text('Jam $hour')),
        ),
      ],
    );
  }
}
