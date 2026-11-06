# ShopFinders — Product Video Preview (20 seconds)

## Web edition (ShopFinder_Web_Complete)

This feature has been merged into the **web** project; its original web-specific
code (`XFileImage`, website recharge links, hosting rules, and existing file
layout) was retained. The product-video uploader uses `XFile.readAsBytes()` +
Firebase Storage `putData()`, rather than native-only `putFile()`. Browser-picked
blob videos use `video_player` network playback, while native files use file
playback through a conditional import. Video validation and full-screen preview
therefore also work in supported browsers.

Browser support for **Record** varies by platform and camera APIs. When the
browser does not offer recording, shopkeepers should upload a short MP4 file
from the device. Video uploads accept **MP4/MOV/M4V** and may reject browser
recordings in WebM; this version does not transcode videos. The Firebase Hosting
web-app Permissions-Policy now permits microphone access, subject to user consent.

## Implemented in this ZIP

- One optional MP4/MOV video per product; add on **Add Product** or **Edit Product**.
- Maximum **20 seconds** and **25 MB**; record with camera or choose from gallery.
- Package-based *simultaneously occupied video slots*: `packages/basic.videoLimit = 20`,
  `packages/standard.videoLimit = 25`, `packages/premium.videoLimit = 30`.
- The shop's `videoLimit` is copied at package activation. For already active
  packages, the server falls back to `packages/{activePackageId}.videoLimit`.
- Atomic quota reservation and release; replacement uses the same slot, deletion
  frees it, product soft-delete frees it, and expired uploads are cleaned up hourly.
- An upper-right **▶ Preview** badge appears only on product images with video
  (home/discovery cards, compact cards, shop product cards, detail toolbar).
- Tap opens a modal video player with play/pause/replay, seek, mute/unmute and
  **full-screen** toggle; toggling does not restart playback.
- No separate video feed and no alteration to ordinary product listings.

## REQUIRED Firebase setup (not automatically deployed)

1. In **Firestore → packages**, add top-level int64 field `videoLimit`: **20**
   (`basic`), **25** (`standard`), **30** (`premium`). The values are editable.
2. **Merge** `PRODUCT_VIDEO_STORAGE_RULES_SNIPPET.txt` into the existing Firebase
   **Storage** rules in the Firebase Console, and **Publish** the merged rules.
   Do not replace your existing Storage rules: this ZIP does not contain them.
   If there are broad `allow write` rules matching `products/videos/**`, restrict
   those to prevent bypassing video upload authorization.
3. From the project folder, run `flutter pub get` to fetch `video_player` and
   update `pubspec.lock`. Run `flutter analyze` and test on a device.
4. Deploy the Cloud Functions in `functions/index.js` and
   `functions/product_videos.js` using your configured Firebase project,
   e.g. `firebase deploy --only functions` after reviewing the target project.
   Scheduled reservation cleanup requires a billing-enabled Firebase project.
5. Existing active shops should have a `videoLimit` and `videoUsed` field set
   the next time they upload a video. The backend uses `packages` as a fallback
   before that. Do **not** directly modify `videoUsed` in client code.

## Acceptance tests

- Basic owner: add 20 videos to 20 different products; attempt 21 fails.
- Replace an existing product's video: uses no new slot, old video removed.
- Delete a video: used decreases; can upload video to a different product.
- Soft delete a product containing a video: server releases the slot.
- Existing product editing and new product creation work without any video.
- Videos of 20 seconds play; videos over 20 seconds or over 25 MB are rejected.
- Normal product without video shows no Preview button.
- Preview appears in top-right on video products; tap does **not** navigate to details.
- Full-screen toggle continues playback at its current position.
- Upgrade/downgrade: existing videos remain, new upload follows current limit.

## Notes and limitations

- Actual `moov/mvhd` movie duration is checked again on the server for standard
  MP4/MOV uploads. Unusual/fragmented videos without this header are rejected.
- Failed video upload **does not delete the underlying product**. Open Edit
  Product to retry.
- Users can record videos with audio where supported by their browser/device.
  This web project does not include an iOS project; if adding an iOS build,
  configure iOS camera, microphone, and photo-library usage descriptions.
- This environment does not include Flutter/Dart, so no compiled APK or on-device
  verification is included. Deploy only after running the tests above.
