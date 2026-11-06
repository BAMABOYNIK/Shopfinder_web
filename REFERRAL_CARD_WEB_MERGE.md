# ShopFinder web: downloadable referral QR card

## What's changed

In **Referral Services → Referrals**, the previous standalone QR preview is
replaced with a downloadable *complete card*: a 7px white outer border, ShopFinder
blue (#0573FA), white text, and a white QR panel. Users without shops see
their account name; shop owners see `Welcome to,` followed by their real shop name.
The card includes the real referral code and a QR representing the existing signup
link. Copy-code, copy-link, sharing and all referral history UI are unchanged.

Click **Download QR Card** to save a true JPEG (.jpg) to the browser's default
Downloads folder (or wherever the browser asks). This is web-specific; it does
**not** use phone Gallery permissions or native mobile plugins. JPEG quality=100,
4:4:4 chroma; card exported at 3x resolution with the white border included.

The shop name is fetched from `shops/{shopId}` of the current `users/{uid}`
account. No fallback dummy referral code is generated.

## Merge

The modified-code ZIP has the same `lib/`, `test/`, and `pubspec.yaml` paths as
the Flutter Web project root (`ShopFinders-shopfinder_web`). Copy the included
files into that root, **merging** `pubspec.yaml` as needed. Or apply the patch:

```sh
cd ShopFinders-shopfinder_web
git apply --check ShopFinder_web_referral_complete.patch
git apply ShopFinder_web_referral_complete.patch
flutter pub get
flutter test test/referral_download_card_test.dart
flutter build web
```

The `pubspec.lock` is *not* included because `flutter pub get` should resolve it
using your installed Flutter/Dart SDK. Dependencies added: `image` and `web`.
The web-only download implementation has a conditional import so native analyzer
and widget tests will not try to compile browser-specific APIs.

## Device/browser verification

1. Sign in as a user without a shop; confirm their name, scan the QR.
2. Sign in as a shop owner; confirm `Welcome to,` and their current shop name.
3. Click download, open the actual `.jpg` file; check border, colours and text.
4. Scan the downloaded JPEG QR with another device and confirm the referral
   signup URL and code match the copied referral link.

**Note:** Flutter SDK was unavailable in the patch-generation environment; run
the above commands and test in Chrome/Firefox/Safari before deployment.
