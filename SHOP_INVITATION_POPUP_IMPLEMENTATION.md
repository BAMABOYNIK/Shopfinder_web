# Shop Invitation – First-time Welcome Follow-up

After the user completes the Home Introduction and selects **Accept & Continue** on the policies page, the customer bottom navigation displays a second, polished blue-and-white modal **only when the signed-in account does not have a shop**.

## Behavior
- Uses the existing authenticated user ID and the `UserGlobal.shopId` loaded from the user’s Firestore record (the same shop check used in the Profile screen).
- If the user has a shop, nothing is shown.
- The user must first finish the 3-page introduction and accept the policies. Viewing it again in Settings does **not** trigger the invitation.
- After **Accept & Continue**, the app returns to Home and waits **4 seconds** (within the requested 3–5 second range) before showing the invitation.
- The invitation is independently recorded **once per signed-in account** in Hive (`shop_invitation_v1_<uid>`) just before opening the dialog; it will not appear on later launches, even after **Not now**.
- During the delay the app checks again that the same user is still logged in, no shop was created, and Home is still mounted. Leaving Home or switching users cancels the popup.
- **Interesting** closes the modal and selects the existing **Profile** tab, where **Become a Shopkeeper** is already available.
- **Not now** closes the modal and keeps the user on the current screen.
- Switching accounts while the dialog is open cannot redirect to the previous account’s Profile.

## UI
- Resolution-independent Flutter vector icons, gradient, sharp typography and rounded card.
- Blue **Interesting** button with white text; secondary **Not now** button.
- Width-limited and scrollable layout to adapt to small screens and large accessibility text.

## Modified files
- `lib/app/modules/customer/home_introduction/home_introduction_overlay.dart` – returns whether first-time introduction was completed.
- `lib/app/modules/customer/customer_widgets/customer_bottom_nav_bar.dart` – chains the invitation onto introduction completion and switches to Profile on interest.
- `lib/app/modules/customer/home_introduction/shop_invitation_overlay.dart` – new eligibility logic and dialog UI.

## Manual checks
1. Fresh account **without** a shop: complete the introduction and accept policies. Home appears, then the invitation shows **4 seconds** later.
2. Tap **Interesting**: invitation closes and Profile tab opens.
3. Fresh account without a shop: tap **Not now**. Stay on Home; reopening the app does not show it again. The same is true after **Interesting**.
4. Account **with** a shop: complete introduction; invitation does not appear.
5. From Settings, open **App Introduction & Policies** again; no invitation appears.
6. Switch accounts or navigate away during the 4-second delay; the invitation is cancelled.
7. Confirm opening the app again does not repeat the popup for the same account.
8. Rotate/small display and accessibility font scale; text and actions remain reachable.
