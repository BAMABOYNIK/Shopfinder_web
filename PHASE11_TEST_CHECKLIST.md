# Phase 11 Test Checklist

1. Create `appSettings/productDiscovery` or open `/discovery_configuration` as an authorized admin.
2. Disable a section and confirm it disappears live from the customer product homepage.
3. Drag sections into a different order and save; confirm the homepage order changes.
4. Change a section limit and confirm no more than that number of products is supplied to the section.
5. Disable City, State, or National reach and confirm the corresponding section is hidden.
6. Confirm missing configuration uses safe defaults and old installations still work.
7. Verify Firestore rules allow customers to read this document but only admins to write it.
