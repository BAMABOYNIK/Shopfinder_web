# Web location permission fix

The project uses `location: ^8.0.1`, which resolves `location_web` 6.x.
That web implementation can throw this Chrome error from `hasPermission()`:

`Failed to execute query on Permissions ... Required member is undefined`

For Web only, this project now skips the `location.hasPermission()` /
`location.requestPermission()` path and requests the browser position directly.
Chrome then owns the normal location permission prompt. Android/iOS permission
handling is unchanged.

Modified files:

- `lib/app/modules/customer/customer_map_view/customer_map_view_controller.dart`
- `lib/app/modules/customer/customer_widgets/LocationPickerBottomSheet.dart`
- `lib/widgets/LocationPickerBottomSheet.dart`

The earlier minimal Web Maps bootstrap fix is retained.
