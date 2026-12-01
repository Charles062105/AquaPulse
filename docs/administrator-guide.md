# Administrator guide

For a screen-by-screen purpose and screenshot layout, see the
[screen guide](screen-guide.md).

## Administrator access

There is no in-app administrator registration or role switch. A trusted
Firebase project owner must provision the account by setting the account's
`users/{uid}.role` to `admin`. Never grant an administrator role through a
customer session. Sign in with the provisioned account to open the admin
dashboard.

## Dashboard

The dashboard shows live order counts, an active-order queue, and paid sales.
Paid sales include only orders that are both `Delivered` and `Paid`. Select an
active order to open its details, or choose **View all** to search and filter
the complete order list. Open **Transaction records** to review payment status,
cash method, paid or due amount, and order status.

## Transaction records

The transaction screen lists orders and supports search by order or customer
and filtering by payment status. The **Recognized sales** summary includes only
orders that are both `Delivered` and `Paid`; paid orders that have not yet been
delivered are not counted as sales. Select a record to open its order details.
For paid orders, expand **View payment audit** to review the recorded amount,
confirmation timestamp, and confirming administrator UID from the immutable
admin action.

Cancellation is disabled for an order whose payment is recorded as `Paid`.
The refund and reversal audit workflow is not implemented, so do not bypass
this restriction by editing Firestore directly.

## Manage orders

From the dashboard, open **Manage orders**. Search by order ID, customer UID,
or recipient name, and optionally filter by status. Select an order to review
its customer, items, fulfillment, payment, and schedule details.

Allowed status transitions follow the order lifecycle:

- `Pending` -> `Confirmed` or `Cancelled`
- `Confirmed` -> `Preparing` or `Cancelled`
- `Preparing` -> `Ready for Pickup` for pickup, or `On Delivery` for delivery,
  or `Cancelled`
- `Ready for Pickup` or `On Delivery` -> `Delivered` or `Cancelled`

Every accepted transition writes immutable status history and an admin action
in the same transaction. A delivery cancellation before dispatch releases its
slot reservation; cancellation after dispatch does not.

### Confirm delivery

Open the order in **Manage orders**, verify the recipient and order items, then
select **Mark as delivered** and confirm the handover. The status change and
admin audit record are written together.

### Confirm cash

Use **Confirm cash received** only when collecting the cash at handover. The
server rules allow an unpaid order to be marked paid only at an eligible
handover status. The amount recorded is the full order total and the
confirmation creates an immutable admin action.

An unpaid order may be cancelled through its valid status transitions. A paid
order cannot be cancelled until an approved refund and audit workflow exists.

## Manage products

Open **Manage products** to add and edit purified-water products. Enter a
positive numeric size followed by a gallon or mL unit (for example,
`3-gallon` or `750 mL`); the app derives its volume for delivery-fee
calculations. Existing equivalent sizes cannot be added again, and the form
shows a message if a duplicate is entered. Set a positive refill price for an
available product. Set **New Container Price (PHP)** if customers can
buy a matching container; leave it blank if containers are not sold for that
size. Checkout charges that price only for matching containers the customer
needs to buy, in addition to the refill price. If a listed package price
includes the first refill, enter the package total minus the refill price as
the new-container price.

Choose **Add Product Image** to upload from the device gallery to Cloudinary.
Aquera first asks for consent, then opens the system photo picker; only the
image selected by the administrator is uploaded. Uploaded images are stored
under `aquera/products`; the image preview is shown while editing. The
Cloudinary `aquera` upload preset must be configured for unsigned uploads.
Because the preset identifier is included in the client app, restrict it to
images and set reasonable file-size and format limits. Never put a Cloudinary
API secret in the app.

Use the availability switch to temporarily stop orders. **Archive** to hide a
product from the customer catalog while preserving its prior availability
setting and all order snapshots; restore it later from the Archived filter.
Products cannot be deleted. Legacy mineral entries are not shown to customers;
archive them or edit them into a configured purified-water refill.

## Manage delivery schedules

Open **Delivery schedules** to create future slots on 15-minute boundaries.
For an existing slot, adjust capacity or open/closed state; its date and time
cannot be changed. Capacity cannot be lowered below the current booking
count. Closing a slot prevents new reservations but does not release existing
bookings.

## Current limitations

The dashboard is a basic live overview, not a paginated reporting system.
Refunds, electronic payment claims, map pins, rider tracking, and in-app
customer cancellation are not implemented. Test image selection and upload
on a physical device before relying on product photo uploads.
