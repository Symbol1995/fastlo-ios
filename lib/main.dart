import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/app_store.dart';
import 'l10n/l10n.dart';
import 'services/ad_service.dart';
import 'services/purchase_service.dart';
import 'state/fastly_controller.dart';
import 'theme/app_theme.dart';
import 'ui/onboarding_page.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final prefs = await SharedPreferences.getInstance();
  final store = AppStore(prefs);
  final purchases = PurchaseService();
  final ads = AdService(store: store);
  final controller = FastlyController(store: store, purchases: purchases, ads: ads);
  purchases.onPro = (_) => controller.unlockPro();
  await purchases.start();
  await ads.initialize();
  if (!controller.isPro) {
    await ads.preloadInterstitial(isPro: false);
  }
  runApp(FastlyApp(controller: controller));
}

class FastlyApp extends StatelessWidget {
  const FastlyApp({super.key, required this.controller});

  final FastlyController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final locale = Locale(controller.localeCode);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Fastly',
          theme: AppTheme.light(),
          locale: locale,
          supportedLocales: L10n.supported,
          localizationsDelegates: const [
            L10nDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: controller.onboarded ? HomeShell(controller: controller) : OnboardingPage(controller: controller),
        );
      },
    );
  }
}
