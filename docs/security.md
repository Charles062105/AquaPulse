# Security boundaries

## Firestore authorization

- Every customer profile is owned by its authenticated UID. Public
  registration creates only the `customer` role; the client cannot elevate a
  role or change profile identity fields.
- Signed-in users can read products. Only admins can create or update them;
  deletion is denied.
- Order creation is limited to the authenticated customer and validates
  catalog prices, availability, totals, and payment method. Customers cannot
  update or delete orders.
- Admin order changes must follow the lifecycle. Status history and
  `adminActions` are immutable and written atomically with each transition.
- Delivery slot capacity and reservations are updated atomically with order
  creation. Pre-dispatch cancellation releases capacity with immutable
  reservation history; post-dispatch cancellation does not. Admin slot edits
  are limited to capacity and open/closed state; release metadata can change
  only in the linked cancellation transaction. Customer capacity increments
  must be linked to a newly created order and reservation. Capacity cannot be
  reduced below current bookings.
- Admins confirm delivery from order details; the status transition and audit
  record must be updated atomically. Admin access depends on a trusted
  `users/{uid}.role` record.
- A catch-all rule denies any collection not explicitly allowed.

## Verification status

The rules unit tests run against the local Firestore emulator and cover profile
ownership and role protection, product access, order ownership and immutable
audit records, catch-all denial, slot capacity and metadata protection, and
pre- versus post-dispatch cancellation. Flutter analysis, unit/widget tests,
and a debug Android build are local checks only.
Rules have not been deployed to the configured production project, and the
production configuration has not been independently verified.

Product image-picker consent and upload still need physical-device
verification. Map/location handling, payment claims, refunds, and production
admin provisioning are not implemented or audited. Admin roles must be
provisioned through a trusted administrative process, never through the app.
