Shop Profile Edit patch

What changed:
- Added top-right Edit action to My Shop Profile.
- Added Edit Shop Profile screen for owner-editable profile fields:
  shop name, categories, sub-category, phone, email, description,
  open/closed status, and shop-card content mode.
- Added access from the edit screen to existing Location, Weekly Timings,
  Logo/Gallery, and Insight editors.
- Added banner add/remove management to the edit screen.
- Removed fake gallery add/delete controls from the read-only profile view.
- Added categories and description to the read-only profile details.
- Improved ShopGlobal refresh behavior and sync after location/gallery/insight updates.
- Fixed AddBannerBottomSheet so its onSave callback is actually invoked.

Protected fields remain non-editable: shopId, ownerId, verification, referral data,
package limits, and usage quotas.

Note: Flutter/Dart SDK was not available in the execution environment, so the patch
could not be run through flutter analyze here. Structural delimiter checks passed.
