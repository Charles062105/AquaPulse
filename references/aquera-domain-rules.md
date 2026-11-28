# Aquera domain rules

Source: the approved Aquera requirements and current project docs. If the code
in the repo contradicts this file, follow the approved requirements and
correct the implementation or documentation.

## Roles
- `customer`: browse, cart, checkout, own orders, own profile.
- `admin`: manage orders, cash payments, products, and delivery slots.
- Public registration always creates a `customer`. Never add UI or code that lets a user pick or change a
  role. Admin roles are set manually in Firebase by a trusted owner.
- Hidden UI is not security. Server rules are the real boundary.

## Firestore collections
- `users/{uid}`
- `products/{productId}` (never deleted; disable with `available: false`)
- `orders/{orderId}` with subcollection `statusHistory`
- `deliverySlots/{YYYY-MM-DD-HH:mm}`
- `deliverySlotReservations/{orderId}` with subcollection `history`
- `adminActions/{actionId}` (immutable audit records)

## Products
- Fields: `name`, `type` (`purified` or `mineral`), `description` (optional),
  `price` (number), `available` (bool), and `imageUrl` (optional).
- Orders store purchase-time snapshots (name, unit price, quantity). Later product edits never change
  historical orders.

## Cart and checkout
- Cart holds product IDs and quantities, in memory only (not persisted).
- Maximum 3 distinct products per order.
- Pickup fee: 0. Delivery below three gallons costs PHP 10; delivery at three
  gallons or more is free. Aggregate refill volume across all order lines;
  each 500 mL bottle contributes approximately 0.132 gallons.
- Delivery needs address, recipient name, and recipient phone. The typed address stays mandatory even when
  a map pin is chosen.
- At order creation, re-read each product from Firestore inside a transaction and use the current price and
  availability. Never trust the client's cart price.
- Clear the cart only after the order is created successfully.

## Order
- ID format: `AQ-YYYYMMDD-<Firestore auto ID>`.
- Initial state: `orderStatus: Pending`, `paymentStatus: Unpaid`, `paidAmount: 0`.

## Status lifecycle
- `Pending` -> `Confirmed` or `Cancelled`
- `Confirmed` -> `Preparing` or `Cancelled`
- `Preparing` -> `Ready for Pickup` (pickup orders), `On Delivery` (delivery orders), or `Cancelled`
- `Ready for Pickup` -> `Delivered` or `Cancelled`
- `On Delivery` -> `Delivered` or `Cancelled`
- `Delivered` and `Cancelled` are final.
- Every admin status change writes a `statusHistory` entry and an `adminActions` record (admin identity,
  previous and new status, server timestamp) atomically with the order update.
- If an order is `Paid`, cancellation is blocked until an approved refund/reversal and audit workflow
  exists. That workflow is not currently implemented.

## Payments
- Methods: `Cash on Pickup`, `Cash on Delivery`.
- Cash: an admin marks `Unpaid` -> `Paid`; payment status is separate from order status.
- InstaPay claims and refunds are not implemented.

## Delivery slots
- Slot ID `YYYY-MM-DD-HH:mm` (24-hour). Each slot has a positive `capacity` and a `bookedCount`.
- Customers can reserve only future, open slots.
- Reservation and order creation are atomic.
- Cancelling before dispatch releases capacity; cancelling after dispatch does not.
- Capacity cannot be set below the active booking count.
- Admin edits may change only capacity and open/closed state. Reservation
  release metadata and history are written only by the linked cancellation
  transaction. Customer capacity increments must be linked to a new order and
  reservation in the same transaction.

## Location
- One optional coordinate per delivery order, stored as a Firestore `GeoPoint`. Reject non-finite or
  out-of-range values. Foreground location only, with explicit permission. No live or background tracking.
- These are constraints for a future location feature; map pins and location capture are not implemented
  in the current app.

## Out of scope for now
Push notifications, Cloud Functions, rider tracking, payment gateway, partial refunds, MFA, in-app account
deletion. Do not start these unless the user asks.