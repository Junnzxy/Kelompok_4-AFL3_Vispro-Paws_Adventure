import 'package:flutter/material.dart';

import 'achievement_view_model.dart';

/// Banner global pencapaian baru (UI-07) yang tampil di atas layar mana pun,
/// termasuk saat berada di layar Dompet.
class AchievementBannerOverlay extends StatelessWidget {
  const AchievementBannerOverlay({
    super.key,
    required this.viewModel,
    required this.child,
  });

  final AchievementViewModel viewModel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) {
            final banner = viewModel.currentBanner;
            if (banner == null) return const SizedBox.shrink();
            return Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Material(
                    elevation: 6,
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.amber.shade100,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: viewModel.dismissBanner,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.emoji_events,
                              color: Colors.amber.shade800,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'Pencapaian Terbuka!',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${banner.title} (+${banner.rewardCoins} koin)',
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: viewModel.dismissBanner,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
