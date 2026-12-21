import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../logic/fasting_math.dart';
import '../services/haptics.dart';
import '../state/fastly_controller.dart';
import '../theme/app_theme.dart';
import 'painters.dart';
import 'paywall_page.dart';
import 'widgets.dart';

class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key, required this.controller});

  final FastlyController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final stats = controller.fastingStats;
        final weight = controller.weightStats;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Text(l10n.t('progress'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _stat(l10n.t('currentStreak'), '${stats.currentStreak}', l10n.t('days'))),
                const SizedBox(width: 10),
                Expanded(child: _stat(l10n.t('longestStreak'), '${stats.longestStreak}', l10n.t('days'))),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _stat(l10n.t('completedFasts'), '${stats.completedFasts}', l10n.t('fasts'))),
                const SizedBox(width: 10),
                Expanded(child: _stat(l10n.t('totalHours'), stats.totalHours.toStringAsFixed(1), l10n.t('hours'))),
              ],
            ),
            const SizedBox(height: 18),
            SectionLabel(l10n.t('weightCoach')),
            SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          weight.latestKg == null
                              ? l10n.t('noWeight')
                              : _weightLabel(l10n, weight.latestKg!, controller.pounds),
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                        ),
                      ),
                      Flexible(
                        child: FilledButton.tonal(
                          onPressed: () => _logWeight(context),
                          child: Text(l10n.t('logWeight'), overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 160,
                    width: double.infinity,
                    child: controller.weights.isEmpty
                        ? Center(child: Text(l10n.t('noWeight'), style: const TextStyle(color: AppColors.muted)))
                        : CustomPaint(
                            painter: WeightChartPainter(
                              values: [
                                for (final entry in ([...controller.weights]..sort((a, b) => a.at.compareTo(b.at))))
                                  FastingMath.displayFromKg(entry.kg, pounds: controller.pounds),
                              ],
                              goal: controller.goalKg == null
                                  ? null
                                  : FastingMath.displayFromKg(controller.goalKg!, pounds: controller.pounds),
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                  Text(l10n.t('toGoal'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: weight.progress,
                      minHeight: 10,
                      color: AppColors.emerald,
                      backgroundColor: const Color(0xFFD7EBE8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(onPressed: () => _setGoal(context), child: Text(l10n.t('goalWeight'))),
                      OutlinedButton(onPressed: () => _setHeight(context), child: Text(l10n.t('height'))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(l10n.t('bmi'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(
                    weight.bmi == null ? '—' : interpolate(l10n.t('bmiValue'), {'n': weight.bmi!.toStringAsFixed(1)}),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.emerald),
                  ),
                  const SizedBox(height: 6),
                  Text(l10n.t('bmiNote'), style: const TextStyle(color: AppColors.muted, height: 1.35, fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SectionLabel(l10n.t('history')),
            if (!controller.isPro)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SoftCard(
                  onTap: () => showPaywall(context, controller),
                  child: Row(
                    children: [
                      const ProBadge(),
                      const SizedBox(width: 10),
                      Expanded(child: Text(l10n.t('unlockHistory'), style: const TextStyle(fontWeight: FontWeight.w700))),
                    ],
                  ),
                ),
              ),
            if (controller.isPro) ...[
              SoftCard(child: _heatmap(context)),
              const SizedBox(height: 12),
              SoftCard(child: _weekly(l10n)),
              const SizedBox(height: 12),
              GradientButton(
                label: l10n.t('exportCsv'),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: FastingMath.csv(controller.sessions)));
                  Haptics.success();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.t('csvCopied'))));
                  }
                },
              ),
              const SizedBox(height: 12),
            ],
            if (controller.visibleHistory.isEmpty)
              SoftCard(child: Text(l10n.t('noHistory'), style: const TextStyle(color: AppColors.muted)))
            else
              for (final session in controller.visibleHistory)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SoftCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l10n.planName(session.planId), style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text(
                                DateFormat.MMMd(l10n.languageCode).add_jm().format(session.end),
                                style: const TextStyle(color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                        Text(FastingMath.formatHms(session.duration), style: const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }

  Widget _stat(String label, String value, String unit) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          Text(unit, style: const TextStyle(color: AppColors.muted)),
        ],
      ),
    );
  }

  String _weightLabel(L10n l10n, double kg, bool pounds) {
    final value = FastingMath.displayFromKg(kg, pounds: pounds).toStringAsFixed(1);
    return interpolate(pounds ? l10n.t('lbValue') : l10n.t('kgValue'), {'n': value});
  }

  Widget _heatmap(BuildContext context) {
    final l10n = L10n.of(context);
    final counts = FastingMath.heatmapCounts(controller.sessions);
    final today = FastingMath.dayKey(controller.now);
    final start = DateTime(today.year, today.month, 1);
    final days = DateTime(today.year, today.month + 1, 0).day;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.t('heatmap'), style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var day = 1; day <= days; day++)
              _heatCell(counts[DateTime(start.year, start.month, day)] ?? 0, day),
          ],
        ),
      ],
    );
  }

  Widget _heatCell(int count, int day) {
    final color = count == 0
        ? const Color(0xFFE7F0EE)
        : count == 1
            ? const Color(0xFF99D5CE)
            : AppColors.emerald;
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
      child: Text('$day', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: count > 1 ? Colors.white : AppColors.ink)),
    );
  }

  Widget _weekly(L10n l10n) {
    final parts = FastingMath.weeklySummary(controller.sessions, controller.now).split('|');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.t('weeklyCoach'), style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(
          interpolate(l10n.t('weekLine'), {'fasts': parts[0], 'hours': parts[1], 'days': parts[2]}),
          style: const TextStyle(color: AppColors.muted),
        ),
      ],
    );
  }

  Future<void> _logWeight(BuildContext context) async {
    final value = await _numberDialog(context, L10n.of(context).t('logWeight'));
    if (value != null) await controller.logWeight(value);
  }

  Future<void> _setGoal(BuildContext context) async {
    final value = await _numberDialog(context, L10n.of(context).t('goalWeight'));
    if (value != null) await controller.setGoalWeight(value);
  }

  Future<void> _setHeight(BuildContext context) async {
    final value = await _numberDialog(context, L10n.of(context).t('height'));
    if (value != null) await controller.setHeightCm(value);
  }

  Future<double?> _numberDialog(BuildContext context, String title) async {
    final controllerText = TextEditingController();
    final l10n = L10n.of(context);
    return showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controllerText,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.t('cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(context, double.tryParse(controllerText.text.replaceAll(',', '.'))),
            child: Text(l10n.t('save')),
          ),
        ],
      ),
    );
  }
}
