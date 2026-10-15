# Phase 7 Test Checklist

1. Sign in as a customer.
2. Open an in-stock product and confirm the bottom button says **Request product**.
3. Open an out-of-stock product and confirm it says **Ask availability**.
4. Test Call and WhatsApp actions with a shop that has a phone number.
5. Open the enquiry sheet, choose Delivery/Pickup/Contact, change quantity, add a note, and submit.
6. Verify `productEnquiries/{id}` is created in Firestore.
7. Verify `products/{productId}.generalAttributes.enquiryCount` increments.
8. Test signed-out behavior; submission should request sign-in.
9. Merge and deploy `firestore/product_enquiries.rules.patch` before production.
10. Run `flutter pub get`, `flutter analyze`, and test on Android/iOS.
