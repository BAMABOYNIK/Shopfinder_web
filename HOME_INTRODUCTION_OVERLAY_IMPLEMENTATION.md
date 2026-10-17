# Home Introduction Overlay – updated policies

This build keeps the existing install-level onboarding unchanged and adds a separate, account-specific introduction overlay on the normal customer Home experience after a successful first login/registration.

## UI
- Exactly 3 pages.
- Dialog outer inset: 12 px.
- Dialog inner padding: 14 px.
- Simple typography, bullets and policy rows; no heavy cards/gradients.
- The underlying Home page remains visible behind the modal overlay.

## Pages
1. **For users** — discovery, nearby businesses/products/services, business details and user-business interaction.
2. **For businesses & providers** — shopkeepers, hotels, motels, restaurants, cafés, home businesses, sellers and service providers; discoverability and responsible listing guidance; no guaranteed customer/sales/profit claims.
3. **Privacy, terms & important policies** — links to the project's current production Terms, Privacy, Seller/Business Terms, Payments & Refunds, Referral & Rewards, Account/Data Deletion, and Contact/Grievance pages. It also summarizes accuracy, lawful use, prohibited/misleading/unsafe content, respectful interaction, enforcement and policy updates.

The final page requires acceptance of the Terms and applicable platform/business policies and acknowledgement of the Privacy Policy before first-time completion.

## Persistence
Completion is stored per Firebase user ID in the existing Hive `appData` box under a versioned key (`home_intro_v3_<uid>`). This is deliberately separate from the original onboarding key.

## Read again
The introduction can be opened again from:
- Customer Settings → **App Introduction & Policies**
- Shopkeeper Settings → **App Introduction & Policies**

Opening it from Settings does not change first-login completion state.

## Existing flows
No onboarding, login, or registration source file was modified for this feature. Successful authentication continues to navigate to the normal customer bottom-nav/Home flow, where the overlay decides whether it needs to appear.
