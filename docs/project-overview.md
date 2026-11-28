# Project overview

Aquera is a customer-facing Flutter application for a water-refill business.
The current app supports account registration and sign-in, customer profile
management, a live product catalog, an in-memory cart, scheduled delivery and
pickup orders, customer order tracking, and an admin dashboard.

## Core workflows

- New accounts receive a Firestore `users/{uid}` profile with the `customer`
  role. Email/password and Google sign-in are supported; Google-created
  profiles receive the customer role and can complete phone and delivery
  details later.
- Signed-in customers can browse, search, filter, and inspect products.
- The cart stores only product IDs and quantities and is cleared when the
  process restarts.
- Checkout re-reads product availability and prices in a Firestore transaction
  and records purchase-time item snapshots with the order. Delivery slot
  capacity is reserved in the same transaction.
- Orders begin in `Pending` and `Unpaid`; customers can track status and view
  their order details.
- Admins can transition orders with immutable status and action records,
  confirm cash at handover, edit products, and manage delivery schedules.
- Admins can review payment records and recognized sales; sales count only
  orders that are both `Delivered` and `Paid`. Paid-order cancellation is
  blocked while the refund and reversal workflow is unavailable.
- Admins can review orders and confirm delivery directly from order details.
- The order lifecycle is `Pending`, `Confirmed`, `Preparing`, `Ready for
  Pickup` (pickup), `On Delivery` (delivery), `Delivered`, and `Cancelled`.
  Cash on Pickup and Cash on Delivery are the only payment methods.

## Scope

Map pins, refunds, payment claims, InstaPay, and production deployment are not
implemented or verified. Product image selection and upload still need
physical-device testing.
The checkout area dropdown currently includes only Bucana, Davao City;
additional serviceable areas need to be explicitly configured.
The Firestore rules have been exercised in the local emulator only. See the
system architecture, database design, security, and emulator testing documents
for current boundaries.

## Guides and readiness

See the [customer guide](customer-guide.md) and
[administrator guide](administrator-guide.md) for implemented workflows.
The [system audit](final-system-audit.md) and
[release readiness checklist](final-release-readiness.md) document what has
been verified and what still blocks a production release.
