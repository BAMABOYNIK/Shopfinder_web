# Report Issue / Suggestion System

## What was added

- A shared `Report Issue / Suggestion` screen for signed-in customers and shopkeepers.
- User can choose `Issue` or `Suggestion`, select a category, enter a title and details, and submit.
- Reports are stored in Firestore collection `feedbackReports`.
- Users can see their 10 most recent reports, current status, and any admin response.
- Firestore security rules allow users to create/read only their own reports and allow admins to review/update reports.
- The admin panel now has an `Issue & Suggestions` sidebar section with search, type/status filters, report details, workflow status, and admin response.

## Firestore document fields

`feedbackReports/{reportId}` stores:

- `userId`
- `userName`
- `userEmail`
- `userRole`
- `shopId`
- `type` (`issue` / `suggestion`)
- `category`
- `title`
- `description`
- `status` (`open` / `in_review` / `resolved` / `closed`)
- `adminNote`
- `createdAt`
- `updatedAt`

## Required deployment step

Deploy the updated Firestore rules from the main app project before testing submissions:

```bash
firebase deploy --only firestore:rules
```

Then rebuild/run the user app and admin panel.

## Main files added/changed

### User app

- `lib/app/modules/feedback/report_feedback_controller.dart`
- `lib/app/modules/feedback/report_feedback_binding.dart`
- `lib/app/modules/feedback/report_feedback_screen.dart`
- `lib/app/routes/app_routes.dart`
- `lib/app/modules/customer/customer_setting_screen/settings_view_page.dart`
- `lib/app/modules/shopkeeper/shop_settings/shop_settings_screen.dart`
- `firestore.rules`

### Admin panel

- `lib/app/module/feedback_reports/feedback_reports_controller.dart`
- `lib/app/module/feedback_reports/feedback_reports_view.dart`
- `lib/app/module/main_view_screen/main_controller.dart`
- `lib/app/module/widgets/app_sidebar.dart`

The admin sidebar/page mapping was also normalized because the existing list and page indexes were out of sync.


## Screenshot / image attachment upgrade
Users can now attach one optional screenshot/photo to a report. See `FEEDBACK_IMAGE_ATTACHMENT_SETUP.md` and `storage.feedback.rules.patch`.
