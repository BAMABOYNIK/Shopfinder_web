# ShopFinder referral QR card update

The **Referral Services → Referrals** tab now previews a branded referral card.
The **Download QR Card** button saves the *entire card* as a high-resolution
JPEG (.jpg) to the device photo gallery, including the actual registration-link QR.
The separate **Share Now**, copy-code, and copy-link actions remain in place.

- Card background uses the application's `AppColors.primary` brand blue,
  enclosed in a 7 px opaque white border that is saved with the image.
- App title, personal/shop heading, and referral code use white lettering.
- Users with a linked shop see `ShopFinder` → `Welcome to,` → their shop's
  name. Other users see `ShopFinder` → their own name.
- Shop names are loaded from the user's actual shop document when present.
- The scannable QR is dark on a white inset to preserve contrast and quiet zone.
- JPEG export uses quality 100 and 4:4:4 chroma sampling for crisp QR edges,
  with the full card captured at 3x pixel ratio. The resulting filename ends
  in `.jpg` and has JPEG-encoded contents.
- No fabricated fallback referral code or unusable QR is shown if the real
  referral code has not loaded yet.

## Build and verify

Run `flutter pub get` from the project root to install the `gal` and `image` dependencies
(and update your local `pubspec.lock`). Then run:

```shell
flutter test test/referral_download_card_test.dart
flutter analyze
```

Test on an Android/iOS device: sign in as a user **without** a shop, then as a
shop owner; download both cards; ensure they appear in Gallery/Photos and that
scanning each QR opens the real registration URL with the matching ref_code.
Android legacy-storage permission and iOS photo-add permission declarations
are included in this update.
