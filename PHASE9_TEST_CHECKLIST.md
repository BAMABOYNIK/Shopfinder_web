# Phase 9 — Enquiry Analytics Test Checklist

1. Sign in as a shopkeeper and open Product Enquiries.
2. Tap the analytics icon in the app bar.
3. Verify 7 days, 30 days, 90 days, and All time filters.
4. Create a new customer enquiry and confirm Total and New increase.
5. Respond to it once and confirm Response rate and Average response update.
6. Change the same enquiry status again and confirm the original respondedAt timestamp is not overwritten.
7. Accept and complete enquiries; verify the conversion funnel.
8. Confirm Home delivery, Store pickup, and Contact shop appear in fulfilment preferences.
9. Confirm requested products are ranked by enquiry volume.
10. Test with no enquiries and with legacy enquiries that have no respondedAt field.

## Firestore index
The existing compound index on productEnquiries(shopOwnerId, createdAt desc) is required.
