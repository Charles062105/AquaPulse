# System architecture

## Application layers

- `lib/app/` owns app startup UI, named routes, shared constants, and validators.
- `lib/core/models/` contains typed Firestore-facing entities.
- `lib/core/services/` wraps Firebase Authentication, Firestore, and platform
  integrations.
- `lib/features/<feature>/` contains feature screens and Provider state
  colocated by feature.

`main.dart` initializes Firebase before rendering the app. It uses
`DefaultFirebaseOptions.currentPlatform` and creates the Auth and Firestore
instances from the same Firebase app. The `AQUERA_USE_FIREBASE_EMULATORS`
compile-time flag defaults to `false`. When enabled, startup uses a named
`aquera-emulator` app with project ID `demo-aquera`, connects Auth to port
`9099` and Firestore to port `8080`, and selects `10.0.2.2` for the Android
emulator or `127.0.0.1` for other targets. The flag does not change the normal
Firebase configuration when it is disabled. `AQUERA_FIREBASE_EMULATOR_HOST`
can override the host in emulator mode, for example to use the development
computer's LAN IP when testing from a physical Android device.

The root `MultiProvider` injects the app-bound Firebase services into
`AuthProvider`, `ProductProvider`, `OrderProvider`, `AdminOrderProvider`, and
`DeliverySlotProvider`. The cart uses an auth-dependent proxy provider and
binds its in-memory state to the current user UID. `MyApp` then builds the
Material application and route table. The authentication provider observes
Firebase Auth and loads the user's Firestore profile. The app gate selects
sign-in, profile recovery, customer home, or the admin dashboard. Named routes
guard signed-in and admin-only destinations.

## Data flow

The catalog provider subscribes to the purified-water product collection and
applies search and size filters in memory. The cart provider retains only
product IDs and quantities. At checkout, customers report existing matching
containers; any missing containers are priced as one-time purchases.
`FirestoreOrderService` reads current refill/container prices and the selected
delivery slot inside a Firestore transaction, snapshots the container
counts/prices, and writes the order, reservation, and slot capacity update
atomically. The customer order provider exposes live
order and status-history streams.

Admin order transitions and cash-payment confirmation are Firestore
transactions. A status transition writes the order, status history, and
immutable `adminActions` record together. Pre-dispatch delivery cancellation
also releases the slot reservation and records its history atomically.
The admin transaction screen reuses the authorized order stream to show
payment status, cash method, paid/due amount, and order status. Its recognized
sales total includes only orders that are both `Delivered` and `Paid`. For a
paid order, the screen reads the linked immutable cash-payment action on demand
to show its amount, timestamp, and confirming administrator UID. Paid orders
cannot transition to `Cancelled` until the refund and reversal audit workflow
is implemented; the service and Firestore rules both enforce this.
Customer slot-count increments are accepted only alongside a newly created
order and reservation. Admin slot edits are limited to capacity and open state;
release metadata and history are tied to the cancellation transaction.
Product and delivery slot administration use their feature providers and
Firebase service abstractions.

Firestore rules are the authorization boundary: they enforce profile ownership
and role protection, signed-in catalog reads, admin-only product writes, and
customer order creation with server-catalog price checks. Admin order changes
must match the permitted lifecycle and immutable audit records. Customer order
updates, deletes, and audit record changes are denied. Admins confirm delivery
from the selected order, and each transition is recorded in the audit log.
The local rules suite runs against the Firestore emulator; production rules
have not been deployed.
