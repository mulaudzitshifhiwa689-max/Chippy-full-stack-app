# Logo Instructions

## Where to place your logo:

1. **File Location**: Place your logo file in this directory: `chippy/assets/icons/`
2. **File Name**: Name your logo file `logo.png`
3. **Recommended Size**: 512x512 pixels (or any square aspect ratio)
4. **File Format**: PNG format (recommended for transparency support)

## Supported Formats:
- PNG (recommended)
- JPG/JPEG
- SVG (if you want to use it as a vector)

## How it works:
- The splash screen will automatically load your logo from `assets/icons/logo.png`
- If no logo is found, it will show a fallback fish icon
- The logo will be displayed in a white rounded container with shadow
- The logo will have smooth fade-in and scale animations

## To add your logo:
1. Save your logo as `logo.png`
2. Place it in this `assets/icons/` folder
3. Run `flutter pub get` to refresh assets
4. The app will automatically use your logo on startup

## Logo Requirements:
- Square aspect ratio (1:1) works best
- High resolution (512x512 or higher)
- Transparent background (PNG) looks best
- Simple design works well at small sizes
