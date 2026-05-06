# App Icon Setup Instructions

## How to Set Your Logo as the App Icon

### Step 1: Prepare Your Logo
1. **Create a square version** of your logo (1024x1024 pixels recommended)
2. **Save it as** `app_icon.png` in the `assets/icons/` folder
3. **Make sure it has** a transparent background (PNG format)

### Step 2: Generate App Icons
You can use online tools or Flutter packages to generate app icons:

#### Option A: Online Tool (Recommended)
1. Go to https://appicon.co/ or https://icon.kitchen/
2. Upload your `app_icon.png` file
3. Download the generated icon pack
4. Extract and replace the files in the following folders:

**Android Icons:**
- `android/app/src/main/res/mipmap-mdpi/ic_launcher.png` (48x48)
- `android/app/src/main/res/mipmap-hdpi/ic_launcher.png` (72x72)
- `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png` (96x96)
- `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png` (144x144)
- `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png` (192x192)

**iOS Icons:**
- `ios/Runner/Assets.xcassets/AppIcon.appiconset/` (various sizes)

#### Option B: Flutter Package
1. Add to `pubspec.yaml`:
```yaml
dev_dependencies:
  flutter_launcher_icons: ^0.13.1
```

2. Add configuration to `pubspec.yaml`:
```yaml
flutter_launcher_icons:
  android: "launcher_icon"
  ios: true
  image_path: "assets/icons/app_icon.png"
```

3. Run: `flutter pub get && flutter pub run flutter_launcher_icons:main`

### Step 3: Update Splash Screen
The splash screen is already configured to use your logo from `assets/icons/logo.png`

### Step 4: Test
1. Run `flutter clean`
2. Run `flutter pub get`
3. Run your app to see the new icon and splash screen

## File Structure
```
assets/icons/
├── logo.png          # For splash screen (any size, will be scaled)
├── app_icon.png      # For app icon (1024x1024 recommended)
└── APP_ICON_SETUP.md # This file
```

## Notes
- The splash screen now shows only your logo on a peach background
- No white container, text, or loading indicator
- Clean, minimal design with just your logo
- App icon will appear on the device home screen and app drawer
