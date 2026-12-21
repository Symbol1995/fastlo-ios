import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../logic/fasting_math.dart';
import '../models/models.dart';
import '../services/haptics.dart';
import '../state/fastly_controller.dart';
import '../theme/app_theme.dart';
import 'widgets.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.controller});

  final FastlyController controller;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  int step = 0;
  String goal = 'lose';
  String experience = 'beginner';
  int eatHours = 8;

  L10n get l10n => L10n.of(context);

  Future<void> _finish({required bool skipped}) async {
    Haptics.success();
    await widget.controller.completeOnboarding(
      skipped: skipped,
      answers: skipped ? null : OnboardingAnswers(goal: goal, experience: experience, eatHours: eatHours),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset('assets/icon.png', width: 44, height: 44),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(l10n.t('appName'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                  ),
                  TextButton(onPressed: () => _finish(skipped: true), child: Text(l10n.t('skip'))),
                ],
              ),
              const SizedBox(height: 18),
              LinearProgressIndicator(
                value: (step + 1) / 4,
                minHeight: 6,
                borderRadius: BorderRadius.circular(99),
                color: AppColors.emerald,
                backgroundColor: const Color(0xFFD7EBE8),
              ),
              const SizedBox(height: 24),
              Expanded(child: _body()),
              GradientButton(
                label: step < 3 ? l10n.t('continue') : l10n.t('landTimer'),
                onPressed: () async {
                  Haptics.light();
                  if (step < 3) {
                    setState(() => step += 1);
                  } else {
                    await _finish(skipped: false);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    switch (step) {
      case 0:
        return _choices(
          title: l10n.t('goalTitle'),
          subtitle: l10n.t('onboardSubtitle'),
          options: [
            ('lose', l10n.t('goalLose'), Icons.monitor_weight_outlined),
            ('energy', l10n.t('goalEnergy'), Icons.bolt_outlined),
            ('routine', l10n.t('goalRoutine'), Icons.spa_outlined),
          ],
          selected: goal,
          onSelect: (value) => setState(() => goal = value),
        );
      case 1:
        return _choices(
          title: l10n.t('expTitle'),
          options: [
            ('beginner', l10n.t('expBeginner'), Icons.flag_outlined),
            ('intermediate', l10n.t('expIntermediate'), Icons.trending_up),
            ('experienced', l10n.t('expExperienced'), Icons.workspace_premium_outlined),
          ],
          selected: experience,
          onSelect: (value) => setState(() => experience = value),
        );
      case 2:
        return _windows();
      default:
        return _result();
    }
  }

  Widget _choices({
    required String title,
    String? subtitle,
    required List<(String, String, IconData)> options,
    required String selected,
    required ValueChanged<String> onSelect,
  }) {
    return ListView(
      children: [
        Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.15)),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 16)),
        ],
        const SizedBox(height: 22),
        for (final option in options) ...[
          SoftCard(
            onTap: () {
              Haptics.select();
              onSelect(option.$1);
            },
            child: Row(
              children: [
                Icon(option.$3, color: AppColors.emerald),
                const SizedBox(width: 12),
                Expanded(child: Text(option.$2, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
                if (selected == option.$1) const Icon(Icons.check_circle, color: AppColors.teal),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _windows() {
    const windows = [10, 8, 6, 4];
    return ListView(
      children: [
        Text(l10n.t('windowTitle'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(l10n.t('windowHint'), style: const TextStyle(color: AppColors.muted, fontSize: 16)),
        const SizedBox(height: 22),
        for (final hours in windows) ...[
          SoftCard(
            onTap: () {
              Haptics.select();
              setState(() => eatHours = hours);
            },
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    interpolate(l10n.t('hoursEat'), {'n': '$hours'}),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
                if (eatHours == hours) const Icon(Icons.check_circle, color: AppColors.teal),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _result() {
    final recommended = FastingMath.recommendPlan(
      OnboardingAnswers(goal: goal, experience: experience, eatHours: eatHours),
    );
    final plan = FastingMath.planById(recommended);
    return ListView(
      children: [
        Text(l10n.t('recommended'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        SoftCard(
          gradient: AppColors.heroGradient,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.planName(plan.id), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(l10n.planBlurb(plan.id), style: const TextStyle(color: Colors.white, height: 1.4)),
            ],
          ),
        ),
        if (plan.pro) ...[
          const SizedBox(height: 14),
          SoftCard(child: Text(l10n.t('recommendedPro'), style: const TextStyle(height: 1.4))),
        ],
      ],
    );
  }
}
