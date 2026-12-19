# MonoMart web • shared version 13 backend

This update uses Shopfinder_web-latest_web (4).zip and the same Firebase project as MonoMart-v13-Updated.zip. Use this guide first. Earlier setup notes describe previous releases.

## Deploy the backend once

The production Functions files match the mobile release. One test checks the web hosting targets instead of Android intent filters. If version 13 is already deployed, compare deployed settings and skip duplicate Functions deployment. Keep this web package's merged firestore.rules and firestore/firestore.indexes.json as the common copy. They include the web admin verification batches, lookup, template history and payout method index. Review live differences before deployment. Keep existing Firebase Storage rules and check the video and feedback snippets against them. This source does not contain a full Storage rules export.

The target names are specific to this repository. Here hosting:app serves monomart.web.app from build/web. hosting:sharing serves monomart-share.web.app from public. The shopfinder target is separate. Never reuse mobile Hosting commands without checking .firebaserc. Keep both clients on one project, one Worker and one set of scheduled functions. No DNS changes for the app, seller, bank or payment endpoints.

## Build and check the website

Use the staging checklist below before publishing. For staging, configure matching Flutter Firebase options, web notification scripts, authorized origins, branding, App Check, OAuth and Hosting targets. The Firebase CLI project argument alone does not retarget the browser.

Set WEB_MAPS_API_KEY to the restricted browser Maps key, WEB_PUSH_VAPID_KEY to the public web push key and FIREBASE_APP_CHECK_WEB_KEY to your web site key where App Check is configured. The build scripts generate web/shopfinder_config.js locally. Never embed private keys. Run from the root

    bash tool/build_web.sh

On Windows use tool/build_web.ps1. Check sign-in, Maps, shop discovery, a new product, upload interruption and retry, video playback, shared links, referral signup, downloads and logout. Test a fresh browser and an existing session. Enable browser alerts from Notifications after upgrading or signing back in. Keep the tab open while saving videos. The browser attempts local compression above 4 MiB on supported devices. If encoding is unavailable or the result does not shrink safely, upload uses the validated original. JPEG and PNG resizing also keeps the original if smaller output cannot be obtained.

The encoder is bundled. To rebuild after source changes, run npm ci and npm run build in tool/media. For local media checks run node --test tool/web_media.test.cjs and python tool/check_browser_media.py from the root. The second command needs Playwright for Python, Chromium and ffmpeg on PATH.

After checking staging and confirming project targets, publish the web app separately

    firebase deploy --only hosting:app --project PROJECT_ID

To publish referral fallback changes, review and deploy hosting:sharing separately. Retain the previous Hosting release for rollback. Do not switch shared senders until both app and web clients have subscribed.

## What changed

| Area | Behavior | Remaining costs or limits |
|---|---|---|
| Discovery | Up to nine initial product previews per shop. Cached images and delayed deeper search. Active-package filter with fallback. | Full shop detail and national fallback can still read many documents. |
| Products | Server-owned usage plus a revision on the shop. Existing shops initialize on demand. | At the limit, missing data or a revision mismatch, creation rechecks listings. Soft deletes can leave an upper bound until a recount. No new daily sweep. |
| Engagement | Server-owned view, wishlist and enquiry counts deduplicate unchanged events. | Validating a repeated event can still read state. |
| Followers | Owner-only aggregate cached for 15 minutes when composing an announcement. | Includes muted followers. It is not an exact push delivery count. |
| Personal inbox | Initially 30 documents, expands on request. Mark all runs in batches of 400. Pending reminders use a listener. | Expanding reruns a larger query. The optional unread counter adds a trigger on private notification writes. |
| Public announcements | One shared feed item, campaign metadata and one topic send per post after activation. | Subscription changes, preference listeners, feed queries and quota checks remain. |
| Media | Resized images, two parallel gallery uploads, cached previews and optional 720p video compression over 4 MiB. | Original video input stays limited to 25 MiB and 20 seconds. Compression can fall back to the validated original. Existing objects remain untouched. |
| Packages | Daily 09:00 India reminder job, three-day warning and expiry event. First pass checks historical records, later passes use a seven-day overlap from the last successful start. | Keep the hourly abandoned-video recovery job too. A warning cannot recover a slot after a crash. |
| Shop hours | Manual closure wins, then weekly schedule including overnight hours, in India time. | Display recalculates on load or rebuild. Server time still governs entitlements. |
| Withdrawals | Union Bank only, manual verification, approved bank CSV and bank reconciliation. | Bank transfer and verification remain operator actions. No automated Bulkpe entry points. |

Payment verification, referral credits, payment webhooks and private messages remain server-controlled. Existing usage resets at verified package activation. There is no new daily customer scan, speculative revenue total or scheduled counter rebuild. See FUNCTION_INVENTORY.md for the 53 actual exports and UPDATE_MANIFEST.json for file changes.

## 1 • Prepare a staging project first

Check .firebaserc and the native, Flutter and browser Firebase settings. They point to the original project. Replace PROJECT_ID in commands with your intended test project and use the matching authenticated credentials. Never include service account keys in the app. Keep existing Razorpay secrets, wallet encryption keys and hosting configuration. Compare production rules and indexes with these complete files before deploying. Decline unrelated deletions. No hosting or DNS changes are needed for the Firebase update.

From the root with Flutter 3.50.3 and Node 22 installed, run

    flutter pub get
    flutter test
    cd functions
    npm ci
    npm test

## 2 • Review withdrawals before deploying rules

From functions with authorized Admin SDK credentials, run

    node scripts/union_preflight.js PROJECT_ID

This reads settings and every withdrawal once per run, printing counts only. Exit 1 means an error. Exit 2 requires manual review of conflicting, legacy or unresolved withdrawals. Confirm walletSettings/default contains payoutProvider=union_bank_bulk and verificationProvider=union_bank_manual. Missing or mismatched providers block new verifications, withdrawals and CSV exports. Keep your existing fee and limits. Confirm account details with the bank. Never relabel or replay historical transfers to clear a check.

If fields is positive, back up settings privately and check dependent admin clients first. Then use the explicit migration and repeat the check.

    node scripts/union_preflight.js PROJECT_ID --move-bank-fields
    node scripts/union_preflight.js PROJECT_ID

This transaction moves bulkCorporateId, bulkDebitAccountNumber and bulkDebitIfsc into privateSettings/bankConfig. It refuses conflicting values. The new rules prevent customers reading default while any of those keys remain. Deploy only after fields and review are both zero. The new private path is available to Admin SDK only. Previous exposure cannot be revoked retroactively.

## 3 • Stage indexes, rules, functions and clients

From the project root, after review

    firebase deploy --only firestore:indexes --project PROJECT_ID
    firebase deploy --only firestore:rules --project PROJECT_ID
    firebase functions:list --project PROJECT_ID

Wait for indexes to be ready. Set existing functions environment values through your normal secure deployment process. Do not overwrite live secrets with examples. Both topic flags default to false. For the complete staging backend run

    firebase deploy --only functions --project PROJECT_ID

For production compare the function inventory, choose targeted deploys, and reject unrelated removals. Keep createShopProduct, sendPushForUserNotification, all payment webhooks, notification reminders, video recovery and existing wallet services. Test the bank verification queue, withdrawal, concurrent exports, bank reply, approval, rejection and locked funds with synthetic data. If a CSV export conflicts, refresh the batch list before retrying. Never send a bank file twice.

Only after checking function logs, external integrations and the bank preflight, retire any actually deployed obsolete functions in the confirmed region. The old source used us-central1. The six names are processBulkpeApprovedPayout, reconcileBulkpePayouts, bulkpeWebhook, adminRefreshBulkpePayout, adminStartBulkpePayout and adminFetchBulkpeBalance. Removing source alone does not retire a live scheduler. Check Cloud Scheduler afterwards. A retired ten-minute job avoids 4,320 scheduled starts in 30 days if previously active. This is not measured savings.

## 4 • Application options

- Default builds use Firebase Storage, the broad discovery fallback and a personal badge listener capped at 100. Deploy the new backend before releasing the client.
- Enable --dart-define=UNREAD_COUNTER=true after deploying syncUnreadCount and the stats rules. One summary listener replaces reading many unread documents. Missing summaries use a count query until the first change. The trigger recomputes only if unread membership changes. Deploying this trigger still incurs invocations on personal notification writes even if a client uses the old badge.
- Enable --dart-define=GEO_SHOPS=true only after confirming Indian shop coordinates are numeric address.latitude and address.longitude and the index is ready. A nearby bounding box plus exact distance is used if at least 20 eligible shops are within 50 km. Search and loading past nearby shops request the full feed. Sparse areas or missing locations use the original national fallback. Disable for legacy coordinate formats.
- Example web build after testing both options

      UNREAD_COUNTER=true GEO_SHOPS=true bash tool/build_web.sh

- Optional on-demand counter check from functions. Each command is read-only unless --apply is appended. Shop repair reads all products in the shop. Keep counts internal and check authorized manual imports separately.

      node scripts/repair_counts.js PROJECT_ID user USER_ID
      node scripts/repair_counts.js PROJECT_ID shop SHOP_ID

## 5 • Public announcements

Release the client with the topic flags off so devices can subscribe first. The build scripts pass WEB_PUSH_VAPID_KEY to Flutter as FIREBASE_WEB_PUSH_VAPID_KEY. Existing web users should click the browser alerts icon once. Test Android, iOS, web, login/logout, token rotation, BOTH accounts, two same-category shops, a muted shop and a selected user. In Notifications → Announcements use the sliders to mute a shop without unfollowing it. Category selection creates no subscriptions.

Once updated clients are in use, set these independently in functions/.env.PROJECT_ID using the actual ID and redeploy the two senders.

    ADMIN_TOPIC_SEND=true
    SHOP_TOPIC_SEND=true

    firebase deploy --only functions:sendAdminNotification,functions:sendShopFollowerNotification --project PROJECT_ID

Older clients cannot receive topic campaigns without subscribing. Avoid dual sending. A closed device can retain earlier subscriptions until it synchronizes. Role and shop topics are public information channels, never access controls. Any signed-in user can read the shared feed. Selected-user sends (up to 200) remain private. Topics use monomart_all, monomart_customers, monomart_shopkeepers and shop_ plus the unpadded Base64URL encoding of the UTF-8 shop ID.

The feed includes earlier posts for currently enabled topics. It reads up to 20 documents per group of 30 topics, merges by time and caches the first page for 30 seconds. Pull to refresh. Push sync caps at 1,990 managed subscriptions per device, with remaining shops in the feed. The dashboard number is personal. Announcement unread counts cover loaded items, with up to 3,000 read IDs and local reminders per device and account.

An external admin console must handle recipientCount=null for topics. No separate admin console was supplied. Accepted means FCM accepted the request. A published campaign consumes one allowance even if push fails. Check history before reposting. To roll back, set the sender flags to false and redeploy them. Retain shared history and personal triggers.

## 6 • Optional Cloudflare R2

Only new public product images and videos are eligible. Shop setup, private uploads, profiles and existing URLs stay on Firebase. This is opt-in. A worker failure during upload can require retry. Do not redirect seller.monomart.in, payment webhooks or the main Firebase site.

1. Create a dedicated private R2 bucket. In cloudflare/wrangler.toml confirm the binding and exact allowed web origins, including your intended web app if different. Keep public bucket access disabled. Use a dedicated Worker custom domain such as media.monomart.in on a zone you control. A Cloudflare account alone does not configure DNS.
2. Generate a strong random secret of at least 32 bytes. Store the same value using wrangler secret put MEDIA_SECRET from cloudflare and firebase functions:secrets:set MEDIA_SECRET from the project root. Never place it in Flutter. Deploy the Worker with Wrangler 4 from cloudflare and attach the custom domain. Set MEDIA_UPLOAD_ORIGIN=https://media.monomart.in without a trailing slash in the intended Functions environment. Redeploy authorizePublicImage and the six product video functions so the secret is bound.
3. Test App Check, CORS, malformed files, 20-second duration, interrupted upload, replacement, deletion and range playback. Then set USE_R2=true in the web build environment. The worker checks time-limited signed uploads and immutable object keys. Product images up to 5 MiB have a default 300 grants per shop per hour. Larger images follow the existing Firebase path. New R2 objects are public by URL. Do not use these URLs for sensitive content.
4. Disable USE_R2 for future uploads to roll back. Keep the Worker and backend secret available for existing videos and URLs. Do not add an expiry lifecycle rule on permanent product paths. Orphaned images or failed deletions can remain. For an optional read-only review, export an authorized S3-compatible list-objects-v2 JSON listing and run from functions

       node scripts/media_inventory.js PROJECT_ID SHOP_ID listing.json https://media.monomart.in

   This compares one shop's product references and lists older candidates only. Check other references and caches before any manual cleanup. It never deletes objects.


## Local verification

Flutter compiled a release web build with all three optional client flags enabled, without live browser keys. All 56 Flutter tests, 85 Node backend and routing tests, and four simulated browser media tests passed. Branding synchronization passed. Wrangler bundled the Worker in dry-run mode. Chromium was missing so real browser encoding is unverified. The offline npm cache was incomplete, so repeat npm ci in a connected build environment. Real Firebase rules, FCM delivery, Cloudflare uploads, payments, traffic and billing require staging validation. No remote changes were made.
