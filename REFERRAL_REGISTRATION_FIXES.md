# Referral registration (with product sharing preserved)

This update extends the previously shared product-sharing project. It retains its product share sheets, product deep links and landing page logic.

## Expected results

- Shared registration link: `https://shopapp-cf253.web.app/register?ref_code=AB12CD34` opens the registration page with `AB12CD34` filled and locked. The name of the referrer is shown after server validation.
- Manual registration code: entering a valid 8-character code in the registration field validates it against the server and shows the referrer's display name. Lowercase letters are converted to uppercase.
- Email/password and **new** Google account sign-up: the validated code is sent to the `createUserProfile` Cloud Function. The function saves `referredBy` and `referredByUserId` in the newly created user's `users/{uid}` document.
- After successful profile creation, the app checks that the returned user profile actually contains the submitted `referredBy` code and `referredByUserId`. It then displays `Referral Applied 🎉` with `Code: AB12CD34` and the welcome message. **No success toast is displayed before saving the referral.**
- Existing Google users signing in from the registration page are **not** incorrectly told the referral was applied. Referrals apply during creation of a new account; the existing account is not changed.
- Bad codes block registration until cleared or corrected (server validation is authoritative). A delayed validation for a previous code cannot mark a new code as valid.
- Referral app links opened while the app is already running can navigate to the registration page; earlier builds mainly handled the splash case.
- Android: when a **new install through Google Play** starts from the hosted `/register?ref_code=...` URL, Hosting redirects with a Play Install Referrer (`ref_code=...`); first launch can recover it and show registration. This depends on Play installing the app and the hosting changes being deployed. iOS deferred referral links are not implemented.

## Deployment dependencies

1. Deploy the existing Cloud Functions `createUserProfile` and `validateReferralCode` if not already live. They were already present in the uploaded project and are not changed by this patch.
2. Deploy Firebase Hosting target `app` for the updated `public/index.html` registration redirect. Keep the earlier product landing function deployed as described in `PRODUCT_SHARING_IMPLEMENTATION.md`.
3. Rebuild and release the app on Android; verify the Play signing fingerprint in your Android App Links association. iOS Universal Links still require configuration.
4. Test **both** `/register?ref_code=...` link opening with the app installed (cold & running) and **manual** code entry, with separate newly registered test accounts.
5. Test one registration using email/password and another using Google sign-up for an account not previously registered.
6. In Firestore, verify each newly registered user's `users/{uid}` document has `referredBy` equal to the submitted code and `referredByUserId` equal to the referrer's UID. The new user's own `referralCode` is different and can be shared with others.
7. Test an invalid code, a rapid change of two codes, a blank code and an already-existing Google account. None should falsely display referral success.

## Verification performed on source ZIP

- New Node regression tests in `functions/test/referral_redirect_page.test.js` pass (valid, invalid and absent referral query strings).
- Existing product-share landing tests pass (3 assertions groups).
- **Not verified:** Flutter analysis/build, Android/iOS on-device links, Cloud Functions live deployment, Firestore live writes and Google Play post-install recovery. Flutter SDK and Firebase credentials were not available in the execution environment. Do not claim production readiness until these are tested.
