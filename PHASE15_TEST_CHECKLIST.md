# Phase 15 – Personalization Test Checklist

## Setup

1. Sign in as a customer.
2. Ensure Firestore rules include `firestore/personalization.rules.patch`.
3. Keep at least 10 products across two or more categories.
4. Give several products a `generalAttributes.brand`, `sellingPrice`, and `inStock` value.

## Behaviour signals

1. Open a product detail page.
2. Confirm `users/{uid}/personalization/profile` is created.
3. Confirm the product category score increases by 5 for a view.
4. Wishlist a product and confirm the category score increases by 20.
5. Submit an enquiry and confirm the category score increases by 40.
6. Confirm a document is written to `users/{uid}/behaviorEvents` for each action.

## Personalized homepage

1. Return to the product listing page and pull to refresh.
2. Confirm **Continue Browsing** contains recently opened products.
3. Confirm **Recommended For You** appears after signals exist.
4. Confirm products from strongly engaged categories appear before unrelated categories.
5. Confirm **Because You Viewed** excludes the recently viewed product itself.
6. Sign out and confirm ordinary discovery still works without personalized sections.

## Search suggestions

1. Open search and type two or more characters.
2. Confirm matching product names and brands appear.
3. Submit a search and reopen search.
4. Confirm the submitted phrase appears with the history icon.
5. Confirm `users/{uid}/searchHistory/{normalizedQuery}` stores count and result count.

## No-result alert

1. Search for a product phrase that has no matches.
2. Confirm the **Notify me when available** card appears.
3. Tap the button.
4. Confirm `users/{uid}/availabilityAlerts/{normalizedQuery}` is created with `status: active`.
5. Test while signed out and confirm the UI reports that sign-in is required.

## Regression checks

1. Category selection still filters products.
2. Existing New, Promoted, Discount and Sale sections still load.
3. Wishlist, recent views and enquiries still complete even if personalization writes fail.
4. Run `flutter analyze` and resolve any project-specific type differences.
