> Earlier launch notes. START_HERE.md supersedes these instructions for the version 13 release.

# ShopFinders media and Firebase changes

This is a source update. No Firebase resources were changed. Existing files retain their size and metadata. No files were bulk deleted. The app still accepts videos of up to 25 MiB and 20 seconds.

## New uploads

| Content | Target longest side | Quality setting |
| --- | ---: | ---: |
| Profile | 640 px | 75 |
| Shop logo | 640 px | 84 |
| Shop gallery and banners | 1600 px | 82 |
| Product main and gallery after crop | 1600 px | 82 |
| Shop insights | 1920 px | 82 |
| Feedback | 1600 px | 80 |

Image picker support varies by platform and format. These are resize targets, not hard byte limits. Check fine print, transparent logos and vertical photos. Product crop quality is set at export to avoid a redundant JPEG pass. Product and shop creation galleries now upload in batches of two. New gallery paths use a monotonic timestamp within the running app to avoid simultaneous filename collisions.

On Android and iOS, eligible videos over 4 MiB use the 720p compression preset with audio before reserving a slot. The app uses the smaller output only if playable locally and within 250 ms of the original duration. It falls back to the validated original if encoding fails. Large videos may take longer to save and require temporary disk space. The original 25 MiB input ceiling still applies before encoding.

Dashboard icons and shop card images use the existing image cache. Product card decode width is limited to 640 pixels for memory use. First downloads still use the stored file. New timestamped assets and tokenized videos request private caching for 30 days. Overwritten images request five minutes and receive a new URL query value on upload. Actual reuse depends on the client. Video playback stays on demand.

## Backend verification

61 Node tests passed locally with Node 24. The functions package targets Node 22. The duration parser was also exercised with six-second FFmpeg files using a local range reader.

| File | Total bytes | Bytes read | Range calls | Result |
| --- | ---: | ---: | ---: | ---: |
| MP4 with metadata first | 4,786,973 | 16,384 | 1 | 6 s |
| MP4 with metadata last | 4,786,973 | 17,826 | 2 | 6 s |
| MOV | 4,786,920 | 17,785 | 2 | 6 s |

This measures the duration check only. The user's upload and video playback are separate. Multiple reads may add operation costs. The parser limits work to 12 reads of up to 16 KiB and 1,024 boxes. Unusual layouts beyond these limits fail validation. As before, the check reads the movie header and does not decode every frame.

The daily expiry query uses the packageExpiryDate index through three days ahead. It retains overdue shops for missed runs and rechecks eligibility in a transaction. Pending recharges without notification events skip shop and package reads. Duplicate engagement events skip unchanged state writes after source validation. Replacing a video skips unchanged shop quota writes. The edit screen uses the URL from the completion response. These changes reduce work per invocation. Trigger schedules are unchanged.

## Release checklist

1. Use a staging Firebase project. The attached project has existing Firebase configuration. Verify the target before deploying anything. No storage rule changes are included.
2. Run `flutter pub get` and review the updated lockfile for the new video_compress dependency. The supplied lockfile has not been regenerated. Run `flutter analyze`, `flutter test` and release builds on supported platforms. Flutter and Dart were unavailable in the editing environment.
3. In functions run `npm ci` and `npm test` on Node 22. Stage completeProductVideo, beginProductVideo, notifyPackageExpiry, notifyRechargeStatus and updateProductEngagement. Verify partial reads against the staging bucket, scheduled expiry pagination and duplicate notification suppression.
4. Test five simultaneous selections, replacement of a cached logo and main image, gallery ordering, portrait video rotation and audio, short clips below 4 MiB, larger clips, 20-second boundaries, cancellation and retry. Confirm older media still opens.
5. Compare equivalent weeks by stored bytes per new item, bytes downloaded per feed visit, successful video completion latency, storage read operations, function execution time and Firestore reads/writes. No billing or traffic data was supplied. A separate inventory and reference check would be needed before reclaiming old or orphaned objects.
