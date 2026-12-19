# Feedback screenshot / image attachments

The Report Issue / Suggestion flow now supports one optional screenshot or image per report.

## User flow
- Tap **Add screenshot or image**.
- Choose **Take photo** or **Choose screenshot / image**.
- Preview, replace, or remove the selected image before submitting.
- Images are compressed/resized by `image_picker` when possible and limited to 8 MB.
- The report is stored in Firestore and the image is stored under:
  `feedback_reports/{userId}/{reportId}/{fileName}`.

## Firestore fields
New reports include:
- `attachmentUrl`
- `attachmentPath`
- `attachmentName`
- `attachmentContentType`
- `attachmentSize`

Reports without an attachment store empty strings and size `0` in these fields.

## Admin flow
The admin Issue Reports & Suggestions page now shows whether a report has an image. Opening **Review** displays the screenshot inline. Clicking the image opens a larger zoomable preview.

## Required Firebase setup
`firestore.rules` has already been updated for the new attachment metadata. Deploy it with:

```bash
firebase deploy --only firestore:rules
```

Firebase Storage rules are project-wide, and this repository did not contain the project's existing Storage rules. To avoid overwriting rules used by existing profile/shop/product uploads, merge the block from `storage.feedback.rules.patch` into the Storage rules currently used by the Firebase project, then deploy those Storage rules.

The admin account must continue to receive the `admin: true` Firebase Auth custom claim, because both Firestore and the provided Storage rule use that claim for admin access.

## iOS permissions
`ios/Runner/Info.plist` now includes camera and photo-library usage descriptions required for choosing/taking an attachment on iOS.
