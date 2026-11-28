# Database design

## `users/{uid}`

Fields: `uid`, `name` (full name), `email`, `phone` (Philippine mobile,
stored as `09` plus nine digits), `role`, optional `address`
(`houseNumberStreet`, `barangay`, `city`, `province`, optional `country` and
`zipCode`), optional `landmark`,
optional `deliveryInstructions`, `createdAt`, and `updatedAt`. Older profiles
that only have `name`, `email`, `phone`, and `role` remain valid. A customer
can create their own profile with role `customer` only. Customers may update
their name, phone, and optional delivery details. They cannot change `role`,
`email`, `uid`, or `createdAt`. Passwords are never stored. Admin profiles must
be provisioned through a trusted administrative process. The rules in this
repository have not been deployed to production.

## `products/{productId}`

Fields: `name`, `type` (`purified`), and `size` (a positive numeric capacity
with a gallon or mL unit, such as `5-gallon`, `1-gallon`, `500-ml`, or
`750 mL`). New records store the derived capacity in
`volumeMilliGallons`, an integer count of thousandths of a gallon; legacy
records may omit it when their size is one of the original supported sizes.
The application derives delivery volume from `size`. Other fields include
optional `description`, numeric refill `price`, optional positive
`containerPrice`, boolean `available`, optional boolean `archived` (defaults
to false for legacy products), and optional `imageUrl`. A missing
`containerPrice` means the matching empty container is not offered for sale;
orders using customer-owned containers are still allowed. Signed-in users can
read products. Admins can create and update purified refill products; deletes
are denied so existing order snapshots remain meaningful. Legacy mineral
records are excluded from the customer catalog and can only be disabled or
archived. Archived products cannot be ordered.

## `orders/{orderId}`

Order IDs follow `AQ-YYYYMMDD-{autoId}`. Each document stores `userId`, item
snapshots (`productId`, `name`, `size`, refill `unitPrice`, `quantity`,
`containerQuantity`, `containerUnitPrice`, `containerSubtotal`, and `subtotal`),
fulfillment and recipient details, optional delivery slot ID, fee and total,
payment method/status, order status, paid amount, and creation time.
`containerQuantity` is the number of new matching containers purchased;
the order preserves their price and includes it in the item subtotal. Admin
transactions add `lastStatusHistoryId` and `lastAdminActionId` for status
changes, or `lastPaymentActionId` for cash payment confirmation.

Orders start as `Pending` and `Unpaid` with paid amount zero. Pickup costs
PHP 0. Delivery costs PHP 10 below three gallons of combined refill volume and
is free at three gallons or more. A 500 mL bottle contributes approximately
0.132 gallons toward the threshold. Cash on Pickup and Cash on Delivery are
the only payment methods. The lifecycle is `Pending` -> `Confirmed` ->
`Preparing` -> `Ready for Pickup` (pickup) or `On Delivery` (delivery) ->
`Delivered`.
Cancellation is allowed from permitted non-final states, including `On
Delivery`, but not after `Delivered`. Rules check product availability, names,
sizes, refill prices and any purchased-container price against the current
product documents and verify the calculated total.
Customers cannot update or delete orders. Admin transitions and cash payment
confirmation require atomic audit records. Paid orders cannot be cancelled
until an approved refund/reversal and audit workflow is implemented; the
current system blocks that transition.

## `deliverySlots/{YYYY-MM-DD-HH:mm}`

Stores `date`, `time`, `startsAt`, `capacity`, `bookedCount`, and `open`.
Customers can reserve future, open slots with available capacity. Admin edits
may change capacity and open/closed state; date, time, and booking metadata
cannot be changed through normal slot edits. Order creation atomically
increments `bookedCount` and creates the matching
`deliverySlotReservations/{orderId}` record. Admin cancellation before
dispatch decrements capacity, marks the reservation inactive, and writes an
immutable reservation history record in the same transaction. Cancellation
after dispatch does not release capacity.

## `deliverySlotReservations/{orderId}`

Stores `orderId`, `slotId`, `userId`, `active`, and `createdAt`. A
pre-dispatch release adds `releasedAt`, `releasedBy`, and `lastHistoryId` and
sets `active` to false. The `history/{historyId}` subcollection records the
release action, admin UID, and server timestamp. The rules require the history
entry and slot decrement to belong to the same cancellation transaction.

## `adminActions/{actionId}`

Immutable audit documents record admin order status transitions and cash
payment confirmations. Status actions include `fromStatus` and `toStatus`;
payment actions record the amount. A matching order field links each action
to the transaction that made it.

## Rules and indexes

`firestore.rules` is the authorization source of truth. No custom composite
indexes are currently required; product name ordering and customer order
filtering use single-field indexes. The rules are tested against the local
emulator; they have not been deployed to the configured production project.
