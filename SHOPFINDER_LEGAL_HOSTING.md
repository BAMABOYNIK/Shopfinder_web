# ShopFinder legal Hosting

The public legal site is stored in `hosting/shopfinder` and deploys to the
Firebase Hosting target `shopfinder`:

```text
https://shopfinder.web.app/privacy-policy
https://shopfinder.web.app/terms
https://shopfinder.web.app/seller-terms
https://shopfinder.web.app/payments-refunds
https://shopfinder.web.app/referral-rewards
https://shopfinder.web.app/account-deletion
https://shopfinder.web.app/contact-grievance
```

Deploy only this site from Android Studio's terminal:

```bash
firebase deploy --only hosting:shopfinder
```

On Windows, `deploy_shopfinder_legal.bat` performs the same deployment.

The existing `public` target remains separate and continues serving the app's
current Play Store/referral behavior. App legal links are centralized in
`lib/app/utils/legal_urls.dart`.

## Before commercial launch

- Replace the operating-location-only disclosure with the complete legitimate
  business/correspondence address required for the final legal setup.
- Verify the policy wording against the production app, SDKs, payment provider,
  package rules, refund window, and referral programme.
- Remove the policy-page review notices and `noindex` directives only after the
  disclosures have been reviewed.
