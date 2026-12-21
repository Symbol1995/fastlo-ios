import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../state/fastly_controller.dart';
import '../theme/app_theme.dart';
import 'banner_ad_bar.dart';
import 'plans_page.dart';
import 'progress_page.dart';
import 'settings_page.dart';
import 'timer_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final FastlyController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.ads.preloadInterstitial(isPro: widget.controller.isPro);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final pages = [
      TimerPage(controller: widget.controller),
      PlansPage(controller: widget.controller),
      ProgressPage(controller: widget.controller),
      SettingsPage(controller: widget.controller),
    ];
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        return Scaffold(
          body: SafeArea(child: pages[index]),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BannerAdBar(controller: widget.controller),
              NavigationBar(
                selectedIndex: index,
                backgroundColor: Colors.white,
                indicatorColor: const Color(0xFFD7EBE8),
                onDestinationSelected: (value) => setState(() => index = value),
                destinations: [
                  NavigationDestination(icon: const Icon(Icons.timelapse_outlined), selectedIcon: const Icon(Icons.timelapse, color: AppColors.emerald), label: l10n.t('timer')),
                  NavigationDestination(icon: const Icon(Icons.grid_view_outlined), selectedIcon: const Icon(Icons.grid_view, color: AppColors.emerald), label: l10n.t('plans')),
                  NavigationDestination(icon: const Icon(Icons.show_chart), selectedIcon: const Icon(Icons.insights, color: AppColors.emerald), label: l10n.t('progress')),
                  NavigationDestination(icon: const Icon(Icons.settings_outlined), selectedIcon: const Icon(Icons.settings, color: AppColors.emerald), label: l10n.t('settings')),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
