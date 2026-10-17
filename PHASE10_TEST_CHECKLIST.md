# Phase 10 test checklist

1. Deploy Functions: `firebase deploy --only functions:updateProductEngagement`.
2. Open Products and confirm the first discovery feed appears after one product page, not after downloading the full collection.
3. Swipe near the final visible section and verify another product page is fetched once.
4. Pull to refresh and verify cache is cleared and page 1 is reloaded.
5. Leave and reopen Products within seven minutes; verify cached data appears immediately.
6. Add/remove a wishlist item and confirm its counter never becomes negative.
7. Open a product and create an enquiry; confirm protected counters update after the callable completes.
8. Run `flutter analyze` and resolve project-specific warnings.
