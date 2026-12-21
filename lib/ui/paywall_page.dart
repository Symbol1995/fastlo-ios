import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../l10n/l10n.dart';
import '../services/haptics.dart';
import '../services/purchase_service.dart';
import '../state/fastly_controller.dart';
import '../theme/app_theme.dart';
import 'widgets.dart';

Future<void> showPaywall(BuildContext context, FastlyController controller) {
  return Navigator.of(context).push(MaterialPageRoute(builder: (_) => PaywallPage(controller: controller)));
}

class PaywallPage extends StatefulWidget {
  const PaywallPage({super.key, required this.controller});

  final FastlyController controller;

  @override
  State<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends State<PaywallPage> {
  String selected = AppConfig.yearlyProductId;

  FastlyController get c => widget.controller;
  L10n get l10n => L10n.of(context);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([c, c.purchases]),
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: Text(l10n.t('fastlyPro'))),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              SoftCard(
                gradient: AppColors.heroGradient,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ProBadge(label: 'FASTLY PRO'),
                    const SizedBox(height: 12),
                    Text(l10n.t('fastlyPro'), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(l10n.t('proSubtitle'), style: const TextStyle(color: Colors.white, height: 1.4)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (c.isPro)
                SoftCard(child: Text(l10n.t('alreadyPro'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
              SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _benefit(l10n.t('proBenefitPlans')),
                    const SizedBox(height: 10),
                    _benefit(l10n.t('proBenefitStages')),
                    const SizedBox(height: 10),
                    _benefit(l10n.t('proBenefitHistory')),
                    const SizedBox(height: 10),
                    _benefit(l10n.t('adFreeBenefit')),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _planCard(
                id: AppConfig.yearlyProductId,
                title: l10n.t('yearly'),
                badge: l10n.t('bestValue'),
                trial: l10n.t('trialBadge'),
              ),
              const SizedBox(height: 10),
              _planCard(
                id: AppConfig.monthlyProductId,
                title: l10n.t('monthly'),
              ),
              const SizedBox(height: 16),
              if (!c.purchases.available || c.purchases.priceFor(selected) == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(l10n.t('storeUnavailable'), style: const TextStyle(color: AppColors.muted)),
                ),
              GradientButton(
                label: l10n.t('subscribe'),
                gold: true,
                onPressed: c.isPro || c.purchases.pending
                    ? null
                    : () async {
                        Haptics.medium();
                        final ok = await c.purchases.buy(selected);
                        if (!ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.t('storeUnavailable'))));
                        }
                      },
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () async {
                  Haptics.light();
                  final result = await c.purchases.restore();
                  if (!context.mounted) return;
                  final message = switch (result) {
                    RestoreResult.restored => l10n.t('restoreOk'),
                    RestoreResult.none => l10n.t('restoreNone'),
                    RestoreResult.unavailable => l10n.t('restoreUnavailable'),
                  };
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
                },
                child: Text(l10n.t('restore')),
              ),
              const SizedBox(height: 16),
              Text(l10n.t('terms'), style: const TextStyle(color: AppColors.muted, height: 1.4, fontSize: 13)),
              const SizedBox(height: 8),
              Text(l10n.t('trialTerms'), style: const TextStyle(color: AppColors.muted, height: 1.4, fontSize: 13)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                children: [
                  TextButton(onPressed: () => _open(AppConfig.privacyUrl), child: Text(l10n.t('privacy'))),
                  TextButton(onPressed: () => _open(AppConfig.termsUrl), child: Text(l10n.t('eula'))),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _benefit(String label) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_circle, color: AppColors.emerald, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.3))),
      ],
    );
  }

  Widget _planCard({required String id, required String title, String? badge, String? trial}) {
    final price = c.purchases.priceFor(id) ?? l10n.t('priceFallback');
    final active = selected == id;
    return SoftCard(
      onTap: () {
        Haptics.select();
        setState(() => selected = id);
      },
      child: Row(
        children: [
          Icon(active ? Icons.radio_button_checked : Icons.radio_button_off, color: AppColors.emerald),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    if (badge != null) ProBadge(label: badge),
                  ],
                ),
                Text(price, style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
                if (trial != null) Text(trial, style: const TextStyle(color: AppColors.amber, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
