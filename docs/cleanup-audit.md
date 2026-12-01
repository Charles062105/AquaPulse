# Aquera Cleanup Audit - Stage 1

**Audit date:** 2026-12-01
**Branch:** `cleanup/aquera-audit`
**Baseline branch:** `main`
**Scope:** Read-only audit; no source cleanup changes have been made.

## 1. Pre-existing Worktree State

The cleanup branch was created from `main` with the existing worktree
unchanged. Before the audit, the worktree already contained these modified
files:

- `README.md`
- `android/app/src/main/AndroidManifest.xml`
- `docs/administrator-guide.md`
- `docs/customer-guide.md`
- `docs/device-test-checklist.md`
- `docs/final-release-readiness.md`
- `docs/final-system-audit.md`
- `docs/system-architecture.md`
- `docs/system-design-test-plan.md`
- `firestore.rules`
- `lib/app/app.dart`
- `lib/features/admin/presentation/admin_dashboard_page.dart`
- `lib/features/admin/presentation/admin_delivery_slots_page.dart`
- `lib/features/admin/presentation/admin_order_detail_page.dart`
- `lib/features/admin/presentation/admin_orders_page.dart`
- `lib/features/admin/presentation/admin_products_page.dart`
- `lib/features/admin/presentation/admin_transactions_page.dart`
- `lib/features/authentication/presentation/auth_actions.dart`
- `lib/features/authentication/presentation/login_page.dart`
- `lib/features/authentication/presentation/register_page.dart`
- `lib/features/authentication/providers/auth_provider.dart`
- `lib/features/cart/providers/cart_provider.dart`
- `lib/features/delivery_slots/providers/delivery_slot_provider.dart`
- `lib/features/checkout/presentation/checkout_page.dart`
- `lib/features/orders/presentation/order_detail_page.dart`
- `lib/features/orders/presentation/order_history_page.dart`
- `lib/features/orders/providers/order_provider.dart`
- `lib/features/products/providers/product_provider.dart`
- `lib/main.dart`
- `lib/models/cash_payment_audit.dart`
- `lib/models/order.dart`
- `lib/services/firestore_order_service.dart`
- `test/auth_provider_test.dart`
- `test/cart_provider_test.dart`
- `test/cash_payment_audit_test.dart`
- `test/checkout_page_test.dart`
- `test/firestore/rules.test.mjs`
- `test/order_model_test.dart`
- `test/product_provider_test.dart`
- `test/widget_test.dart`

Pre-existing untracked paths:

- `docs/images/`
- `docs/screen-guide.md`
- `test/delivery_slot_provider_test.dart`
- `test/order_history_page_test.dart`
- `test/order_provider_test.dart`

These paths were preserved without modification. `firestore.rules` is
protected and was already modified before this audit.

## 2. Baseline

### File Counts

Source counts, excluding dependency/build directories:

| Area | Count |
|---|---:|
| `lib/` | 50 |
| `test/` source files | 27 |
| `docs/` | 14 |

The repository also contains assets under `docs/images/`; no application
asset directory or `pubspec.yaml` asset declaration was found.

### `lib/` Tree

```text
lib/
  app/
    admin_navigation_bar.dart
    app.dart
    app_constants.dart
    app_dialogs.dart
    auth_gate.dart
    customer_navigation_bar.dart
    placeholder_page.dart
    routes.dart
    validators.dart
  features/
    admin/
      presentation/
      providers/
    authentication/
      presentation/
      providers/
    cart/
      presentation/
      providers/
    checkout/
      presentation/
    delivery_slots/
      providers/
    home/
      presentation/
    orders/
      presentation/
      providers/
    products/
      presentation/
      providers/
    profile/
      presentation/
  firebase_options.dart
  main.dart
  models/
  services/
```

### Verification Baseline

| Check | Result |
|---|---|
| `flutter analyze` | 0 issues |
| `flutter test` | 93 passed, 2 failed, 95 total |
| Firestore emulator suite | 23 passed, 0 failed |
| `validate_dart.py` | Not run: no repository copy or referenced skill script was found |
| Protected-file diff | `firestore.rules` already has a pre-existing diff; it was not changed by this audit |

The two baseline Flutter failures are in `test/widget_test.dart`:

- `signed-out app starts on login and registration is routable`
- `password reset success uses a privacy-aware dialog`

The failures report missing/mismatched widget text and hit-test offsets.
They are baseline failures and will not be weakened or deleted.

### Pubspec Dependencies

Direct dependencies:

- `firebase_core`
- `cloud_firestore`
- `firebase_auth`
- `google_sign_in`
- `cloudinary_public`
- `image_picker`
- `http`
- `provider`
- `cupertino_icons`

Direct dev dependencies:

- `flutter_test`
- `flutter_lints`

### Firestore Collections

Evidence comes from `_firestore.collection(...)` and rules test usage:

- `users`
- `products`
- `orders`
- `statusHistory` subcollection under `orders/{orderId}`
- `deliverySlots`
- `deliverySlotReservations`
- `adminActions`
- `history` subcollection under `deliverySlotReservations/{reservationId}`

### Principal Firestore Fields

Protected collection and field names must not change.

**Users/profile:** `uid`, `name`, `email`, `phone`, `role`, `address`,
`houseNumberStreet`, `barangay`, `city`, `province`, `country`, `zipCode`,
`landmark`, `deliveryInstructions`, `createdAt`, `updatedAt`.

**Products:** `name`, `type`, `size`, `volumeMilliGallons`, `description`,
`price`, `containerPrice`, `available`, `archived`, `imageUrl`.

**Orders:** `userId`, `items`, `fulfillment`, `deliveryAddress`,
`recipientName`, `recipientPhone`, `deliverySlotId`, `fee`, `total`,
`paymentMethod`, `orderStatus`, `paymentStatus`, `paidAmount`, `createdAt`,
and item fields `productId`, `name`, `size`, `unitPrice`, `quantity`,
`containerQuantity`, `containerUnitPrice`, `containerSubtotal`, `subtotal`.

**Status and admin actions:** `fromStatus`, `toStatus`, `changedBy`,
`changedAt`, `actionType`, `orderId`, `adminUid`, `amount`, `createdAt`,
`lastStatusHistoryId`, `lastAdminActionId`, `lastPaymentActionId`.

**Delivery slots:** `date`, `time`, `startsAt`, `capacity`, `bookedCount`,
`open`, `lastReservationOrderId`, `lastReleaseOrderId`.

**Slot reservations:** `orderId`, `slotId`, `userId`, `active`, `createdAt`,
`releasedAt`, `releasedBy`, `lastHistoryId`, `action`, `changedBy`, `changedAt`.

### Named Routes

- `/login`
- `/register`
- `/home`
- `/products`
- `/product-detail`
- `/cart`
- `/checkout`
- `/orders`
- `/order-detail`
- `/profile`
- `/admin`
- `/admin/orders`
- `/admin/products`
- `/admin/transactions`
- `/admin/order-detail`
- `/admin/delivery-slots`

## 3. Audit Findings

### SAFE

No source removal is classified SAFE in Stage 1.

Evidence:

1. `flutter analyze` reports zero issues, so there are no analyzer-proven unused
   imports or local declarations.
2. `lib/app/placeholder_page.dart` is reachable from `AppRoutes.productDetail`
   and `AppRoutes.orderDetail`; it is not unused.
3. `lib/app/app_constants.dart` is referenced by cart totals, checkout, and
   order models.
4. `lib/app/app_dialogs.dart` is referenced across authentication, profile,
   checkout, and admin presentation code.
5. No application assets are declared in `pubspec.yaml`, and no
   `AssetImage`, `Image.asset`, `rootBundle`, or `assets/` references were
   found.
6. No TODO/FIXME markers or obviously empty Dart files were found.

### NEEDS CHECK

1. **`cupertino_icons` dependency**
   - Evidence: direct dependency in `pubspec.yaml`, but no `Cupertino` or
     `cupertino_icons` reference was found in `lib/`, `test/`, or Android.
   - Stage 4 decision only after checking transitive/package-lock and build
     requirements.

2. **Repeated delivery fee and volume rules**
   - Evidence: `AppConstants.deliveryFee`, `Order.deliveryFee`, and checkout
     volume/fee logic overlap; delivery pricing also exists in
     `FirestoreOrderService`.
   - Verify server/client snapshots and test assertions before deduplicating.

3. **Repeated status transition rules**
   - Evidence: `OrderStatus.allowedNext`, `AdminOrderService` switch/guards,
     and `firestore.rules` independently enforce status transitions.
   - This is defense-in-depth and must not be blindly consolidated across
     client and server boundaries.

4. **Repeated payment/cancellation logic**
   - Evidence: paid/cash rules appear in admin service, order provider,
     emulator rules, and transaction UI.
   - Verify all transitions and immutable audit behavior before refactoring.

5. **Repeated card/error/loading UI patterns**
   - Evidence: private metric cards, product cards, order cards, load errors,
     empty states, and confirmation dialogs are spread across presentation
     files.
   - Consolidate only when Stage 3 shows identical behavior and at least two
     real call sites.

6. **Repeated Firestore operations**
   - Evidence: order reads exist in `FirestoreOrderService`,
     `AdminOrderService`, and providers.
   - Verify transaction boundaries, streams, and authorization behavior before
     extracting shared operations.

7. **Large presentation files**
   - Candidates include `admin_products_page.dart`, `checkout_page.dart`,
     `register_page.dart`, `profile_page.dart`, and `admin_order_detail_page.dart`.
   - Splitting would be worthwhile only if mixed unrelated responsibilities are
     confirmed; file size alone is not proof.

8. **Outdated or duplicated documentation**
   - Evidence: separate system design/test plan, audit, screen guide, customer,
     administrator, architecture, database, security, and readiness documents
     overlap topics.
   - Read both sides before merging or deleting; no doc is SAFE at this stage.

9. **Baseline widget-test failures**
   - Evidence: two pre-existing failures in `test/widget_test.dart`.
   - No test assertions or app behavior are to be changed until root causes are
     understood.

### DO NOT TOUCH

1. `firestore.rules`
   - Protected by the user; schema and authorization behavior must stay fixed.
   - It is already modified in the pre-existing worktree.

2. `firestore.indexes.json`, `firebase.json`, `.env*`, and signing/configuration
   files
   - Protected or currently outside the cleanup scope.

3. `lib/firebase_options.dart` and `android/app/google-services.json`
   - Protected Firebase configuration, unless explicit approval is received.

4. Collection names and Firestore field names/types
   - Changing these would alter persisted schema and rules behavior.

5. `AppRoutes` route constants and the `routes` map
   - Protected route behavior; no route removal or rename.

6. Existing test assertions
   - User explicitly protects assertions; only imports or paths may change after
     a file move.

7. Existing features marked implemented
   - Registration, Google sign-in, profile, catalog, cart, checkout, order
     tracking, admin workflows, products, slots, cash confirmation, and
     transactions have live call sites or tests and must be preserved.

## 4. Cleanup-Stage Summary

There are no confirmed SAFE code-removal items at this stage. The audit is
clean of deletion candidates, so Stage 2 should make no removals unless a
later search uncovers a proof-level unused item.
