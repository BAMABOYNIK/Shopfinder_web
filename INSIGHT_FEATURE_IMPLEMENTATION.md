# Insight photo feature

## What was added

- Dedicated `insightImages` field on each shop document.
- Package-controlled Insight photo count.
- Shopkeeper **Manage Insights** screen with multi-image upload, delete, usage count, and shop-card display choice.
- HD/original file upload to Firebase Storage under `shops/insights/`.
- Customer shop-card Insight strip shown beneath banners when the shop chooses `Insights`.
- Customer shop-detail Insight strip shown immediately beneath banners.
- Fullscreen photo viewer with horizontal slide navigation and pinch-to-zoom/pan.

## Package configuration

The active recharge flow already copies `packages/{packageId}.limitations` into `shops/{shopId}.categoryLimits` when a package is activated.

Add an `Insight` number to each package's `limitations` map. The number is the maximum Insight photos that package may publish.

Example only (choose the actual counts for your plans):

```text
limitations: {
  All: 50,
  premium: 5,
  recommended: 5,
  trending: 5,
  Insight: 10
}
```

A missing/zero Insight allowance means the shop cannot publish Insight photos. Existing uploaded photos above a downgraded plan's limit remain stored, but customer UI only exposes the currently entitled count; the shopkeeper must remove extras before saving new Insight changes.

Accepted compatibility keys are `Insight`, `Insights`, `insight`, `insights`, and `insightPhotos`. Use `Insight` for new package documents.

## Firestore fields

`shops/{shopId}`:

```text
insightImages: ["https://...", "https://..."]
shopCardContentMode: "products" | "insights"
categoryLimits.Insight: 10
```

## Main files

- `lib/app/widgets/insight_gallery.dart`
- `lib/app/modules/shopkeeper/shop_insight/`
- `lib/app/data/models/shop_model.dart`
- `lib/app/data/services/storage_service.dart`
- `lib/app/modules/customer/customer_dashboard/widgets/shopcard.dart`
- `lib/app/modules/customer/customers_shop_details/customers_shop_details_screen.dart`
- `lib/app/modules/shopkeeper/shop_dashboard/shop_dashboard_screen.dart`
- `lib/app/routes/app_routes.dart`

## Manual test checklist

1. Add an `Insight` allowance to a package and activate that package for a shop.
2. Open shopkeeper dashboard → **Insights** → **Manage Insights**.
3. Add photos up to the package limit and save.
4. Confirm selecting more photos than remaining slots only accepts the allowed count.
5. Choose **Insights** as Shop card content and save.
6. Open customer dashboard: Insight photos should appear beneath banners instead of products for that shop card.
7. Tap an Insight photo: it should open fullscreen; swipe left/right between photos; pinch to zoom; pan after zooming.
8. Open customer shop detail: Insights should appear immediately beneath banners.
9. Switch Shop card content back to **Products** and confirm products return on the customer shop card.
10. Reduce the package Insight limit and confirm no new upload can exceed the new allowance.
