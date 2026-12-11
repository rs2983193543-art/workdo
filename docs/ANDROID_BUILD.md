# WORKDO Android Build Instructions

## 1. Prerequisites

- Node.js 20+ and npm
- Expo CLI (`npx expo`) and EAS CLI (`npm install -g eas-cli`)
- Android Studio + Android SDK 34+ (for local APK/AAB builds) or an Expo EAS account (for cloud builds)
- Real Google Maps API key configured in `mobile/app.json` (`expo.android.config.googleMaps.apiKey`) and `EXPO_PUBLIC_GOOGLE_MAPS_API_KEY` before building production Android maps.

## 2. Configure Production Environment (`mobile/.env`)

```env
EXPO_PUBLIC_API_URL=https://api.yourdomain.com/api/v1
EXPO_PUBLIC_WS_URL=wss://api.yourdomain.com/ws
EXPO_PUBLIC_GOOGLE_MAPS_API_KEY=your_android_maps_key
EXPO_PUBLIC_RAZORPAY_KEY_ID=rzp_live_or_test_key_id
```

## 3. Generate Native Android Project & Build Locally

```bash
cd mobile
npx expo prebuild --platform android
cd android
# Debug APK:
./gradlew assembleDebug
# Release AAB (requires keystore configured in android/app/build.gradle):
./gradlew bundleRelease
```

The debug APK outputs at `mobile/android/app/build/outputs/apk/debug/app-debug.apk`.

## 4. Cloud Build via Expo EAS

```bash
cd mobile
eas login
eas build:configure
# Preview APK for internal QA testing:
eas build -p android --profile preview
# Production AAB for Google Play Console:
eas build -p android --profile production
```

## 5. Required Android Runtime Permissions Verification

Verify the following permissions defined in `mobile/app.json` on a real Android device:
- `ACCESS_FINE_LOCATION` & `ACCESS_COARSE_LOCATION` (Customer map pin & Worker live GPS)
- `RECORD_AUDIO` (15-second voice note capture)
- `CAMERA` & `READ_MEDIA_IMAGES` (Problem photos, completion photos, and Worker KYC docs)
