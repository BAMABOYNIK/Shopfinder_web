# Follow Shop implementation

Implemented requirements:
1. Existing referral flow is unchanged. After referral succeeds, if referrer user has `shopId`, referred user automatically follows it with `source: referral`.
2. UI uses `Follow` before following and `Followed` after; never `Not followed`.
3. No new followed-shops page. Saved & Recent > Shops merges followed and bookmarked shops.
4. Recharge package limit is read from `packages/{packageId}.limitations.notifications`; package activation copies it to shop `categoryLimits` and resets `notificationUsage` to 0.
5. Follower totals are not displayed. Backend stores recipient counts only for future analytics.
6. Bookmark (`savedShops`) remains independent and never subscribes the user to notifications.

Firestore package example:
```
limitations: {
  All: 200,
  newInArea: 5,
  premium: 7,
  recommended: 4,
  trending: 5,
  notifications: 5
}
```

One notification credit = one shopkeeper campaign sent to all eligible followers, not one credit per recipient.

Deployment:
- Add `notifications` values to package documents.
- Merge `firestore/follow_shop.rules.patch` into your active Firestore rules and deploy.
- Deploy Functions after the new JS file/export is present.
- `firebase deploy --only functions:sendShopFollowerNotification`

Testing:
- Bookmark only -> appears as Bookmarked; no follower relation.
- Manual Follow -> Followed; follower relation exists.
- Existing referral code from a user with shopId -> referred user follows that shop.
- Unfollow does not remove bookmark; removing bookmark does not unfollow.
- Package notification limit blocks sends after `notificationUsage == categoryLimits.notifications`.
