
# Phase 17 — Order Request Workflow Test Checklist

## Shopkeeper
1. Open Product Enquiries and accept a new enquiry.
2. Confirm one `orderRequests/{enquiryId}` document is created.
3. Open the receipt icon in Product Enquiries.
4. Move an order through Confirmed → Preparing → Ready → Completed.
5. For delivery, test Ready → Out for delivery → Completed.
6. Confirm invalid transitions are blocked.
7. Confirm every update creates a customer notification.

## Customer
1. Open Profile → My Orders.
2. Confirm the accepted enquiry appears with quantity and fulfilment method.
3. Cancel a Confirmed request and verify its status changes to Cancelled.
4. Confirm cancellation is unavailable after Preparing begins.
5. Confirm live status updates and shop messages appear.

## Security
1. A different customer must not read another customer's orders.
2. A different shopkeeper must not update another shop's orders.
3. Customers must not change orders to Completed or Preparing.
4. Deploy and test the Phase 17 composite indexes.

## Local validation
```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```
