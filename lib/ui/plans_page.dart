import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../logic/fasting_math.dart';
import '../models/models.dart';
import '../services/haptics.dart';
import '../state/fastly_controller.dart';
import '../theme/app_theme.dart';
import 'paywall_page.dart';
import 'widgets.dart';

class PlansPage extends StatelessWidget {
  const PlansPage({super.key, required this.controller});

  final FastlyController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final free = FastingMath.catalog.where((p) => !p.pro).toList();
        final pro = FastingMath.catalog.where((p) => p.pro).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Text(l10n.t('plans'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            SectionLabel(l10n.t('freePlans')),
            for (final plan in free) _PlanTile(controller: controller, plan: plan),
            const SizedBox(height: 8),
            SectionLabel(l10n.t('proPlans')),
            for (final plan in pro) _PlanTile(controller: controller, plan: plan),
            const SizedBox(height: 8),
            SectionLabel(l10n.t('customPlan')),
            SoftCard(
              onTap: () async {
                Haptics.select();
                if (!controller.isPro) {
                  if (context.mounted) await showPaywall(context, controller);
                  return;
                }
                if (context.mounted) await _openCustom(context);
              },
              child: Row(
                children: [
                  const Icon(Icons.tune, color: AppColors.emerald),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.t('customPlan'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        Text(l10n.t('customHint'), style: const TextStyle(color: AppColors.muted)),
                      ],
                    ),
                  ),
                  if (!controller.isPro) const ProBadge() else const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openCustom(BuildContext context) async {
    final l10n = L10n.of(context);
    var hours = controller.customPlan?.fastHours ?? 16;
    var start = controller.preferredStartHour;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.canvas,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModal) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.t('customPlan'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  Text('${l10n.t('fastHours')}: ${hours.toStringAsFixed(0)} h'),
                  Slider(
                    value: hours,
                    min: 12,
                    max: 48,
                    divisions: 36,
                    activeColor: AppColors.emerald,
                    onChanged: (value) => setModal(() => hours = value),
                  ),
                  Text('${l10n.t('preferredStart')}: ${start.toStringAsFixed(0)}:00'),
                  Slider(
                    value: start,
                    min: 0,
                    max: 23,
                    divisions: 23,
                    activeColor: AppColors.teal,
                    onChanged: (value) => setModal(() => start = value),
                  ),
                  GradientButton(
                    label: l10n.t('savePlan'),
                    onPressed: () async {
                      await controller.saveCustomPlan(fastHours: hours, startHour: start);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({required this.controller, required this.plan});

  final FastlyController controller;
  final FastingPlan plan;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final selected = controller.planId == plan.id;
    final locked = !FastingMath.isUnlocked(plan, isPro: controller.isPro);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        onTap: () async {
          Haptics.select();
          if (locked) {
            if (context.mounted) await showPaywall(context, controller);
            return;
          }
          await controller.selectPlan(plan);
        },
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: locked ? AppColors.goldGradient : AppColors.heroGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  plan.fastHours >= 24 ? '${plan.fastHours.toInt()}h' : '${plan.fastHours.toInt()}:${plan.eatHours.toInt()}',
                  style: TextStyle(color: locked ? AppColors.ink : Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.planName(plan.id), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  Text(l10n.planBlurb(plan.id), style: const TextStyle(color: AppColors.muted)),
                ],
              ),
            ),
            if (locked) const ProBadge() else if (selected) const Icon(Icons.check_circle, color: AppColors.teal),
          ],
        ),
      ),
    );
  }
}
