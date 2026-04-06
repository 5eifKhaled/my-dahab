# Dahab App — أسعار الذهب 🇪🇬

A Flutter app to track gold prices in Egypt.

## Setup Instructions

### 1. Copy files into your project
Replace the contents of your `dahab_app` project with these files:
- `lib/main.dart`
- `lib/models/gold_price.dart`
- `lib/screens/home_screen.dart`
- `lib/screens/calculator_screen.dart`
- `lib/widgets/price_card.dart`
- `lib/widgets/price_chart.dart`
- `pubspec.yaml`

### 2. Install dependencies
```bash
flutter pub get
```

### 3. Run the app
```bash
flutter run
```

## Project Structure
```
lib/
├── main.dart                  # App entry point
├── models/
│   └── gold_price.dart        # Data model + mock service
├── screens/
│   ├── home_screen.dart       # Main prices screen
│   └── calculator_screen.dart # Gold calculator
└── widgets/
    ├── price_card.dart        # Karat price card
    └── price_chart.dart       # 7-day line chart
```

## Features
- Live-style gold prices (24K, 21K, 18K, 14K) in EGP per gram
- 7-day price chart (tap any karat to switch)
- Gold value calculator
- Arabic + English UI

## Next Steps
- Connect a real gold price API (metals-api.com or goldpricez.com)
- Add push notifications for price alerts
- Add price history beyond 7 days
- Publish to Google Play
