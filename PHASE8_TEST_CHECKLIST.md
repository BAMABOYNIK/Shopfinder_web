# Phase 8 test checklist

1. Sign in as a customer and submit a product enquiry.
2. Open Profile -> My Activity -> Enquiries and confirm status is "Waiting for shop response".
3. Sign in as the owner of that shop.
4. Open the chat/enquiry icon in the shop dashboard AppBar.
5. Filter by New and open the enquiry.
6. Mark it Contacted, Accepted, Unavailable, or Completed and optionally add a message.
7. Return to the customer account and confirm the status/reply updates in real time.
8. Open Notifications and confirm a product enquiry update notification appears.
9. Verify another shopkeeper cannot update an enquiry belonging to a different owner.

Required Firestore composite indexes are listed in `firestore/firestore.indexes.phase8.json`.
