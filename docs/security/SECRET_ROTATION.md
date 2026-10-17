# Immediate Secret Rotation Required

The source package previously contained a Firebase service-account JSON file and a hard-coded Razorpay server secret. Both have been removed from this Phase 16 package, but removal does not invalidate credentials that may already have been copied or committed.

## Required actions

1. In Google Cloud Console, disable/delete the exposed service-account key and create a replacement only if a non-Google runtime truly needs one. Cloud Functions using `firebase-admin` should rely on Application Default Credentials and normally need no JSON key.
2. In Razorpay Dashboard, regenerate the exposed API secret. Do not reuse the old secret.
3. Store Razorpay server credentials in Firebase Functions configuration or Secret Manager.
4. Search Git history and deployed artifacts for the old credentials. Rewrite history when the repository was pushed publicly or shared broadly.
5. Review Firebase Authentication, Cloud Audit Logs, Razorpay payment logs, and function logs for suspicious use.

## Configure Firebase Functions

```bash
firebase functions:config:set \
  razorpay.key_id="rzp_live_or_test_key" \
  razorpay.key_secret="new_server_secret" \
  razorpay.webhook_secret="new_webhook_secret"
```

Deploy only after rotating the values:

```bash
firebase deploy --only functions
```

For newer Functions deployments, migrate these values to Google Secret Manager before public launch.
