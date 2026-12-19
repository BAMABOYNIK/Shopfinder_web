# Phase 17 screen connections

## Customer

- Bottom navigation Products -> `ViewProductsScreen`
- Product filter button -> `ProductFilterSheet`
- Discovery sections -> `DiscoverySectionWidget` -> `ProductCardV2`
- Profile -> My Activity -> `CustomerEngagementScreen`
- Profile -> My Orders -> `CustomerOrdersScreen`

## Shopkeeper

- Shop Dashboard chat icon -> `ProductEnquiriesScreen`
- Product Enquiries receipt icon -> `OrderRequestsScreen`
- Product Enquiries analytics icon -> `ProductEnquiryAnalyticsScreen`

## Admin

- Route `/discovery-configuration` -> `DiscoveryConfigurationScreen`
- This app ZIP does not include the separate admin-panel navigation shell. Add an admin menu item there that opens `AppRoutes.discoveryConfigurationScreen`, or copy the module into the admin project.

## Routes added

- `/customer-engagement`
- `/product-enquiries`
- `/product-enquiry-analytics`
- `/discovery-configuration`
