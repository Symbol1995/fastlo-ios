import 'package:fasting/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('English, German, and Arabic expose the same keys', () {
    const keys = [
      'appName',
      'startFast',
      'endFast',
      'fastlyPro',
      'terms',
      'restore',
      'privacy',
      'eula',
      'adFreeBenefit',
      'plan_lean168',
      'stage_ketosis',
      'disclaimerBody',
    ];
    for (final locale in L10n.supported) {
      final l10n = L10n(locale);
      for (final key in keys) {
        expect(l10n.t(key), isNot(equals(key)), reason: '${locale.languageCode} missing $key');
        expect(l10n.t(key), isNotEmpty);
      }
    }
  });

  test('Arabic strings are localized and RTL-ready', () {
    final ar = L10n(const Locale('ar'));
    expect(ar.t('timer'), 'المؤقت');
    expect(ar.t('fastlyPro'), 'فاستلي برو');
    expect(ar.languageCode, 'ar');
    expect(L10n(const Locale('en')).t('adFreeBenefit'), '100% Ad-Free Experience');
    expect(L10n(const Locale('de')).t('adFreeBenefit'), '100 % werbefreies Erlebnis');
    expect(ar.t('adFreeBenefit'), 'تجربة خالية من الإعلانات بنسبة 100٪');
  });

  test('interpolation fills placeholders', () {
    expect(interpolate('Hello {name}', {'name': 'Fastly'}), 'Hello Fastly');
  });
}
