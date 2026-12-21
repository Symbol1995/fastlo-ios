# Fastly: Weight Loss & Fasting

iPhone-only Flutter app for intermittent fasting, hydration, and a local weight coach. All fasting logs, plans, weight entries, and preferences stay on device. Fastly Pro is an auto-renewable StoreKit subscription.

- **Home screen name:** Fastly
- **Bundle ID:** `app.fastlo.fasting`
- **Version:** 1.0.0+1
- **Minimum iOS:** 15.0, portrait, iPhone only

## Develop

```bash
flutter pub get
flutter analyze
flutter test
python3 tool/check_privacy.py ios/Runner/PrivacyInfo.xcprivacy
python3 tool/check_icons.py
```

Regenerate App Store icons from `tool/icon_fastly_emerald.jpg`:

```bash
python3 tool/make_icon.py
```

## Subscriptions

- Monthly: `fastlo_pro_monthly`
- Yearly: `fastlo_pro_yearly` (7-day free trial)

Privacy Policy: https://symbol1995.github.io/meme-creator-privacy-policy/fastlo/  
Terms of Use: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
