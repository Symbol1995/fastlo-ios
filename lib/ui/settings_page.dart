import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../l10n/l10n.dart';
import '../services/haptics.dart';
import '../services/purchase_service.dart';
import '../state/fastly_controller.dart';
import '../theme/app_theme.dart';
import 'paywall_page.dart';
import 'widgets.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.controller});

  final FastlyController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Text(l10n.t('settings'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            SoftCard(
              onTap: () => showPaywall(context, controller),
              gradient: controller.isPro ? AppColors.goldGradient : AppColors.heroGradient,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          controller.isPro ? l10n.t('alreadyPro') : l10n.t('unlockPro'),
                          style: TextStyle(
                            color: controller.isPro ? AppColors.ink : Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          l10n.t('proSubtitle'),
                          style: TextStyle(color: controller.isPro ? AppColors.ink : Colors.white, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: controller.isPro ? AppColors.ink : Colors.white),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SoftCard(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.t('restore')),
                    trailing: const Icon(Icons.restore),
                    onTap: () async {
                      final result = await controller.purchases.restore();
                      if (!context.mounted) return;
                      final message = switch (result) {
                        RestoreResult.restored => l10n.t('restoreOk'),
                        RestoreResult.none => l10n.t('restoreNone'),
                        RestoreResult.unavailable => l10n.t('restoreUnavailable'),
                      };
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
                    },
                  ),
                  const Divider(),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(l10n.t('language'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      _lang(context, 'en', l10n.t('english')),
                      _lang(context, 'de', l10n.t('german')),
                      _lang(context, 'ar', l10n.t('arabic')),
                    ],
                  ),
                  const Divider(height: 28),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(l10n.t('weightUnit'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(value: false, label: Text(l10n.t('kg'))),
                      ButtonSegment(value: true, label: Text(l10n.t('lb'))),
                    ],
                    selected: {controller.pounds},
                    onSelectionChanged: (value) => controller.setPounds(value.first),
                  ),
                  const Divider(height: 28),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text('${l10n.t('waterGoal')}: ${controller.waterGoalMl} ${l10n.t('ml')}'),
                  ),
                  Slider(
                    value: controller.waterGoalMl.toDouble(),
                    min: 1000,
                    max: 5000,
                    divisions: 16,
                    activeColor: AppColors.teal,
                    onChanged: (value) => controller.setWaterGoal(value.round()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.t('disclaimer'), style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(l10n.t('disclaimerBody'), style: const TextStyle(color: AppColors.muted, height: 1.4)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SoftCard(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.t('privacy')),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => launchUrl(Uri.parse(AppConfig.privacyUrl), mode: LaunchMode.externalApplication),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.t('eula')),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => launchUrl(Uri.parse(AppConfig.termsUrl), mode: LaunchMode.externalApplication),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.t('resetData'), style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700)),
                    onTap: () => _reset(context),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _lang(BuildContext context, String code, String label) {
    final selected = controller.localeCode == code;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) async {
        Haptics.select();
        await controller.setLocale(code);
      },
    );
  }

  Future<void> _reset(BuildContext context) async {
    final l10n = L10n.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.t('resetData')),
        content: Text(l10n.t('resetConfirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.t('cancel'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.t('reset'))),
        ],
      ),
    );
    if (ok == true) await controller.resetAll();
  }
}
