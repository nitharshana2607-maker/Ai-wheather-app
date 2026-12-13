# AI Weather Assistant (Android)

A beginner-friendly Flutter weather app using the free Open-Meteo forecast and geocoding APIs.

## Included
- City search (default city: Chennai)
- Current temperature, feels-like temperature, humidity and wind
- Next-hours temperature cards
- 7-day forecast
- Rule-based weather assistant with simple English/Tamil keyword support
- Refresh by pulling down

## Important
This first release is an AI-style assistant prototype, not a trained generative AI model. Its chat answers are generated from the current weather data using simple rules. Do not treat forecasts as emergency warnings.

## Requirements to build an APK
- Flutter SDK (stable)
- Android Studio with Android SDK
- Android device or emulator

## Build on Windows
1. Install Flutter: https://docs.flutter.dev/get-started/install/windows/mobile
2. Install Android Studio and Android SDK.
3. Extract this ZIP.
4. Open the `ai_weather_assistant` folder in VS Code or Android Studio.
5. In a terminal, run:
   ```bash
   flutter doctor
   flutter pub get
   flutter run
   ```
6. To create an installable APK:
   ```bash
   flutter build apk --release
   ```
7. Find the APK here:
   `build/app/outputs/flutter-apk/app-release.apk`
8. Transfer the APK to your Android phone, open it, and allow installation from that source if Android asks.

## Build an APK using GitHub Actions
1. Create a GitHub repository and upload all files in this folder.
2. Open the **Actions** tab.
3. Run the workflow named **Build Android APK**.
4. When it finishes, open the workflow run and download the `ai-weather-assistant-apk` artifact.
5. Extract the artifact ZIP on your phone and install the APK.

## Data source
Open-Meteo:
- https://open-meteo.com/
- https://open-meteo.com/en/docs
- https://open-meteo.com/en/geocoding-api

The app requests live data over the internet. No API key is required for this prototype. Check Open-Meteo's current terms and usage limits before public/commercial release.
