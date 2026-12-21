import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../logic/fasting_math.dart';
import '../models/models.dart';
import '../services/haptics.dart';
import '../state/fastly_controller.dart';
import '../theme/app_theme.dart';
import 'painters.dart';
import 'paywall_page.dart';
import 'widgets.dart';

class TimerPage extends StatefulWidget {
  const TimerPage({super.key, required this.controller});

  final FastlyController controller;

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  Timer? _ticker;

  FastlyController get c => widget.controller;
  L10n get l10n => L10n.of(context);

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (c.isFasting) c.tick();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final remaining = c.remaining;
        final overtime = c.isFasting && remaining.isNegative;
        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _header(),
                    const SizedBox(height: 8),
                    Center(child: _ring(overtime)),
                    const SizedBox(height: 12),
                    Center(child: _stagePill()),
                    const SizedBox(height: 16),
                    _times(),
                    const SizedBox(height: 16),
                    GradientButton(
                      label: c.isFasting ? l10n.t('endFast') : l10n.t('startFast'),
                      gold: c.isFasting,
                      onPressed: c.isFasting ? _endFast : _startFast,
                    ),
                    const SizedBox(height: 18),
                    _hydration(),
                    const SizedBox(height: 14),
                    _tip(),
                    const SizedBox(height: 18),
                    SectionLabel(l10n.t('timeline')),
                    _timeline(),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _header() {
    final stats = c.fastingStats;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.t('appName'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              Text(l10n.planName(c.currentPlan.id), style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
          child: Text('🔥 ${stats.currentStreak}', style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        if (c.isPro) ...[const SizedBox(width: 8), const ProBadge()],
      ],
    );
  }

  Widget _ring(bool overtime) {
    final remaining = c.remaining;
    return SizedBox(
      width: 280,
      height: 280,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(280, 280),
            painter: FastingRingPainter(progress: c.isFasting ? c.ringProgress : 0, active: c.isFasting, overtime: overtime),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                c.isFasting ? l10n.t('elapsed') : l10n.t('notFasting'),
                style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                FastingMath.formatHms(c.isFasting ? c.elapsed : Duration.zero),
                style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, letterSpacing: -1, color: AppColors.ink),
              ),
              const SizedBox(height: 4),
              Text(
                !c.isFasting
                    ? interpolate(l10n.t('fastingWindow'), {'n': c.currentPlan.fastHours.toStringAsFixed(c.currentPlan.fastHours % 1 == 0 ? 0 : 1)})
                    : overtime
                        ? '${l10n.t('overtime')} ${FastingMath.formatHms(remaining)}'
                        : '${l10n.t('remaining')} ${FastingMath.formatHms(remaining)}',
                style: TextStyle(color: overtime ? AppColors.amber : AppColors.emerald, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stagePill() {
    final stage = c.isFasting ? c.stage : FastingMath.stages.first;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFE7F7F4),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${l10n.t('stageNow')}: ${l10n.stageName(stage.id)}',
        style: const TextStyle(color: AppColors.emerald, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _times() {
    final start = c.activeFast?.start ?? c.now;
    final goal = c.activeFast?.goalTime ?? start.add(c.currentPlan.fastDuration);
    final fmt = DateFormat.MMMd(l10n.languageCode).add_jm();
    return SoftCard(
      child: Row(
        children: [
          Expanded(child: _timeCell(l10n.t('startTime'), fmt.format(start), c.isFasting ? () => _editStart(start) : null)),
          Container(width: 1, height: 42, color: AppColors.line),
          Expanded(child: _timeCell(l10n.t('goalTime'), fmt.format(goal), c.isFasting ? () => _editGoal(goal) : null)),
        ],
      ),
    );
  }

  Widget _timeCell(String label, String value, VoidCallback? onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          children: [
            Text(label, style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(value, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
            if (onTap != null) Text(l10n.t('edit'), style: const TextStyle(color: AppColors.teal, fontSize: 12, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _hydration() {
    final progress = (c.waterMl / c.waterGoalMl).clamp(0.0, 1.0);
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.water_drop_outlined, color: AppColors.teal),
              const SizedBox(width: 8),
              Expanded(
                child: Text(l10n.t('hydration'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ),
              Flexible(
                child: Text(
                  interpolate(l10n.t('ofGoal'), {'current': '${c.waterMl}', 'goal': '${c.waterGoalMl}'}),
                  textAlign: TextAlign.end,
                  style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 420),
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 10,
                color: AppColors.teal,
                backgroundColor: const Color(0xFFD7EBE8),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.tonal(
              onPressed: () async {
                Haptics.light();
                await c.addWater();
              },
              child: Text(l10n.t('addWater')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tip() {
    final index = FastingMath.tipIndex(c.now, 7);
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.t('dailyTip'), style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(l10n.tip(index), style: const TextStyle(color: AppColors.muted, height: 1.4)),
        ],
      ),
    );
  }

  Widget _timeline() {
    return Column(
      children: [
        for (final stage in FastingMath.stages) _stageCard(stage),
        if (!c.isPro)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SoftCard(
              onTap: () => showPaywall(context, c),
              child: Row(
                children: [
                  const ProBadge(),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l10n.t('unlockStages'), style: const TextStyle(fontWeight: FontWeight.w700))),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _stageCard(MetabolicStage stage) {
    final active = c.isFasting && c.stageIndex == stage.index;
    final locked = !c.isPro && !active;
    final countdown = c.isFasting && active ? FastingMath.countdownToNextStage(c.elapsed) : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        onTap: locked ? () => showPaywall(context, c) : null,
        child: Opacity(
          opacity: locked ? 0.55 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: active ? AppColors.teal : AppColors.line,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(l10n.stageName(stage.id), style: const TextStyle(fontWeight: FontWeight.w800))),
                  Text(
                    stage.endHour == null ? '${stage.startHour.toInt()}h+' : '${stage.startHour.toInt()}–${stage.endHour!.toInt()}h',
                    style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              if (c.isPro || active) ...[
                const SizedBox(height: 8),
                Text(l10n.stageScience(stage.id), style: const TextStyle(color: AppColors.muted, height: 1.4)),
              ],
              if (c.isPro && countdown != null) ...[
                const SizedBox(height: 6),
                Text(
                  interpolate(l10n.t('nextStageIn'), {'time': FastingMath.formatHms(countdown)}),
                  style: const TextStyle(color: AppColors.emerald, fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _startFast() async {
    Haptics.medium();
    await c.startFast();
  }

  Future<void> _endFast() async {
    Haptics.medium();
    if (!mounted) return;
    final mood = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SummarySheet(controller: c),
    );
    if (mood == null) return;
    await c.endFast(mood: mood == 'skip' ? null : mood);
    Haptics.success();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.t('sessionSaved'))));
    await c.ads.maybeShowInterstitialAfterFast(isPro: c.isPro, onboarded: c.onboarded);
  }

  Future<void> _editStart(DateTime start) async {
    final date = await showDatePicker(context: context, initialDate: start, firstDate: start.subtract(const Duration(days: 2)), lastDate: c.now);
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(start));
    if (time == null) return;
    await c.updateStart(DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _editGoal(DateTime goal) async {
    final date = await showDatePicker(context: context, initialDate: goal, firstDate: c.activeFast!.start, lastDate: c.activeFast!.start.add(const Duration(days: 3)));
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(goal));
    if (time == null) return;
    await c.updateGoalTime(DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }
}

class _SummarySheet extends StatefulWidget {
  const _SummarySheet({required this.controller});
  final FastlyController controller;

  @override
  State<_SummarySheet> createState() => _SummarySheetState();
}

class _SummarySheetState extends State<_SummarySheet> {
  String mood = 'good';

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final c = widget.controller;
    final streak = c.fastingStats.currentStreak + 1;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 42, height: 5, decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(99)))),
          const SizedBox(height: 16),
          Text(l10n.t('fastComplete'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          SoftCard(
            child: Column(
              children: [
                _row(l10n.t('duration'), FastingMath.formatHms(c.elapsed)),
                const SizedBox(height: 8),
                _row(l10n.t('stageReached'), l10n.stageName(c.stage.id)),
                const SizedBox(height: 8),
                _row(l10n.t('currentStreak'), interpolate(l10n.t('streakCelebrate'), {'n': '$streak'})),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(l10n.t('moodTitle'), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final id in ['great', 'good', 'ok', 'tough', 'skip'])
                ChoiceChip(
                  label: Text(l10n.mood(id)),
                  selected: mood == id,
                  onSelected: (_) => setState(() => mood = id),
                ),
            ],
          ),
          const SizedBox(height: 16),
          GradientButton(label: l10n.t('saveFast'), onPressed: () => Navigator.pop(context, mood)),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(color: AppColors.muted))),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
  }
}
