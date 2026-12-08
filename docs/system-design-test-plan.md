# Chapter 2: Aquera system design and test documentation

**Baseline date:** 2026-11-30
**Project:** Aquera purified-water refill ordering system  
**Status:** Documents the implemented system and local verification. It is not
a production approval or a claim that every planned activity is complete.

## V. Scope and assumptions

Aquera supports customer registration and sign-in, profile management,
purified-water catalog browsing, an in-memory cart, pickup and delivery
checkout, order tracking, and administrator order/product/schedule workflows.
Cash on Pickup and Cash on Delivery are the only payment methods.

This plan reflects the current repository and approved business rules. It does
not add online payments, refunds, rider tracking, or map-pin capture. The
proposed Gantt dates are a planning baseline, not a record of work already
completed. Production Firebase settings, release signing, Google OAuth
configuration, and physical-device image-picker behavior still require owner-led
verification.

## VI. Wireframe and prototype inventory

The supplied reference includes image-based wireframes. No Aquera wireframe
images were supplied with this task, so this section records the implemented
screen inventory rather than presenting unverified mockups.

| User role | Implemented screen or route | Main purpose |
|---|---|---|
| Customer | Login and registration | Email/password access, Google sign-in, and customer account creation |
| Customer | Home and product catalog | Navigate customer features, search products, and inspect product details |
| Customer | Cart and checkout | Review quantities and place pickup or delivery orders |
| Customer | Order history and order details | Review owned orders, item snapshots, and status history |
| Customer | Profile | Manage customer name, phone, and delivery details |
| Administrator | Dashboard and order list | Review order activity and navigate authorized admin functions |
| Administrator | Order details | Review an order and perform permitted audited actions |
| Administrator | Product management | Add/edit products, upload images, and change availability/archive state |
| Administrator | Delivery schedules | Create schedules and manage capacity/open state |
| Administrator | Transaction records | Filter payment records and inspect linked cash-payment audits |

## VII. User interface manual

This manual follows the customer and administrator flows implemented in the
current Flutter application. It excludes appliance-store features in the
reference document that Aquera does not implement, including favorites,
ratings, inventory stock-in/stock-out, and online payment.

### Customer workflow

1. **Open the app and access an account.** The authentication gate checks the
   current session and profile, then opens the appropriate customer or admin
   destination. Signed-out users can sign in with email/password or Google,
   select registration, or request a password-reset email.
2. **Complete the customer profile.** Registration creates a customer account.
   The customer can manage their name, Philippine mobile number, and saved
   delivery details in Profile. Google-created profiles can complete missing
   contact details there.
3. **Browse the catalog.** Browse available purified-water products, search
   the catalog, and open a product to review its details. Archived or
   unavailable products cannot be ordered.
4. **Manage the cart.** Add products, change quantities, or remove items. The
   in-memory cart supports up to three distinct products and is not persisted
   across an app-process restart.
5. **Choose checkout fulfillment.** Select Pickup or Delivery and provide a
   contact name and valid Philippine mobile number for either option. Delivery
   also requires the service area, street details, and an available future
   delivery slot. The currently configured service area is Bucana, Davao City.
6. **Review and place the order.** Enter existing-container counts for each
   product size. Confirm any charge for new containers. Review the total:
   Pickup has no delivery fee; Delivery below three gallons adds PHP 10, and
   Delivery at three gallons or more has no delivery fee. Submit using Cash on
   Pickup or Cash on Delivery. Current prices and availability are checked
   again when the order is committed.
7. **Track orders and sign out.** Open My Orders to review order details and
   status history. Manage saved contact details in Profile and use the app's
   sign-out action to end the session.

### Administrator workflow

1. **Access the admin area.** Sign in with an account whose administrator role
   was provisioned through a trusted process. Public registration cannot grant
   an administrator role.
2. **Review the dashboard and orders.** Use the live dashboard and order list
   to inspect orders. Open an order to review its customer, items,
   fulfillment, payment, and schedule details.
3. **Process an order.** Apply only the permitted status transitions. Each
   accepted transition records order status history and an immutable admin
   action. Confirm delivery at handover. Confirm cash only when collecting it
   at handover; paid orders cannot be cancelled while refund/reversal handling
   is unavailable.
4. **Review transactions.** Search or filter payment records. Recognized sales
   include only orders that are both Delivered and Paid. A paid order links to
   its immutable payment audit details.
5. **Manage products.** Add or edit a product, configure availability, or
   archive/restore it. Product records are not deleted. Product images may be
   selected from the device and uploaded to Cloudinary after the administrator
   approves the photo-selection prompt.
6. **Manage delivery schedules.** Create future schedules and adjust capacity
   or open/closed state without rewriting booking metadata.

## VIII. Use case diagram

The diagram shows the principal actors and the system boundary. The customer
can access customer workflows only; administrator use cases are separately
authorized by the app and Firestore rules. Public registration never grants an
administrator role.

```mermaid
flowchart LR
    customer[Customer]
    admin[Administrator]
    firebase[Firebase Authentication and Cloud Firestore]
    cloudinary[Cloudinary image service]

    subgraph aquera["Aquera application"]
        UC1((Register / sign in))
        UC2((Manage profile))
        UC3((Browse and search catalog))
        UC4((Manage cart))
        UC5((Place pickup order))
        UC6((Place delivery order))
        UC7((Track own orders))
        UC8((Manage products))
        UC9((Manage delivery schedules))
        UC10((Process orders and cash payments))
        UC11((Review transaction records))
        UC12((Confirm delivery))
    end

    customer --- UC1
    customer --- UC2
    customer --- UC3
    customer --- UC4
    customer --- UC5
    customer --- UC6
    customer --- UC7

    admin --- UC1
    admin --- UC8
    admin --- UC9
    admin --- UC10
    admin --- UC11
    admin --- UC12

    UC1 --- firebase
    UC2 --- firebase
    UC3 --- firebase
    UC5 --- firebase
    UC6 --- firebase
    UC7 --- firebase
    UC8 --- firebase
    UC9 --- firebase
    UC10 --- firebase
    UC11 --- firebase
    UC12 --- firebase
    UC8 --- cloudinary
```

### Use-case summary

| Actor | Use case | Main outcome and controls |
|---|---|---|
| Customer | Register / sign in | Authenticated account; customer profile only |
| Customer | Manage profile | Own contact and delivery details are validated and saved |
| Customer | Browse and search catalog | Active supported purified-water refills are shown |
| Customer | Manage cart | Quantity changes are supported; no more than three distinct products |
| Customer | Place pickup order | Requires contact name and Philippine mobile number; Cash on Pickup; no delivery address or slot reservation |
| Customer | Place delivery order | Requires contact name, Philippine mobile number, address details, and a valid open future slot; applies the three-gallon fee rule |
| Customer | Track own orders | Reads only the customer's order history and status |
| Administrator | Manage products | Add/edit, set availability, and archive/restore; records are not deleted |
| Administrator | Manage delivery schedules | Configure capacity and availability while preserving booking integrity |
| Administrator | Process orders and cash payments | Apply allowed status transitions and record cash received with audit history |
| Administrator | Confirm delivery | Review order details, confirm handover, and save the audited status transition |
| Administrator | Review transaction records | Search/filter orders by payment state, inspect cash-payment audit details, and recognize sales only when Delivered and Paid |
| Firebase Authentication / Cloud Firestore | Support application workflows | Authenticate users and enforce the data authorization boundary |
| Cloudinary | Store product images | Image upload is used by administrator product management |

## IX. Conceptual framework

The framework uses an Input–Process–Output model with validation, authorization,
and feedback as controls around every operation.

![AQUÉRA conceptual framework](images/aquaera-conceptual-framework.svg)

### Business-rule constraints represented

- Product availability, archived state, supported size, and current price are
  checked again when the order is committed; client-calculated prices are not
  authoritative.
- Container purchase counts are explicit. New matching containers are charged
  only when the customer does not already have enough.
- Pickup has no delivery fee. Delivery below three gallons incurs PHP 10;
  delivery at three gallons or more has no delivery fee. Volume is aggregated
  across order lines; a 500 mL bottle contributes approximately 0.132 gallons.
- Pickup and delivery require a valid contact name and Philippine mobile
  number. Delivery also requires an address and future open slot with capacity;
  order creation and reservation are atomic.
- Orders preserve item, size, price, container, and total snapshots.
- Sales are counted only for orders that are both Delivered and Paid.
- Paid orders cannot be cancelled until a refund/reversal and audit workflow
  exists; the current service and Firestore rules block that transition.
- Customer registration cannot grant administrator privileges.

## X. Gantt chart

This is a forward-looking nine-week completion plan, starting 2026-11-30.
Dates are provisional and require agreement from the project owner. Production
activities are gated on approved Firebase staging/production configuration,
administrator provisioning, and release signing.

![AQUÉRA proposed nine-week Gantt chart](images/aquaera-gantt-chart.svg)

| Activity | Duration | Proposed responsibility | Description | Dependency |
|---|---:|---|---|---|
| Confirm acceptance criteria and owners | 5 working days | Project owner and project lead | Confirm release scope, acceptance criteria, and accountable owners | None |
| Approve test matrix and release scope | 5 working days | Project lead and QA | Agree the required tests and release scope | Acceptance criteria and owners confirmed |
| Close agreed in-scope gaps | 10 working days | Flutter/backend developer | Implement only the gaps approved for this release | Approved scope |
| Complete customer and administrator tests | 10 working days | QA and developers | Run customer/admin tests and resolve verified regressions | Approved test matrix; testable build |
| Verify Firestore rules in isolated staging | 10 working days | Backend developer and QA | Verify rules against the approved staging project and test cases | Isolated staging configuration |
| Physical-device auth and image-picker QA | 10 working days | QA and project owner | Validate supported-device sign-in and image selection/upload | Test build, approved accounts, and device access |
| Configure app ID and release signing | 10 working days | Project owner and release engineer | Approve application ID and configure release signing | Owner approval and signing materials |
| Verify Firebase/OAuth and production checklist | 10 working days | Project owner and developer | Verify approved Firebase/OAuth settings and release checklist | Approved project configuration and credentials |
| Customer/admin UAT and defect retest | 5 working days | Customer/admin representatives and QA | Complete acceptance scenarios and retest reported defects | Candidate build and test environment |
| Owner review and release decision | 5 working days | Project owner | Review evidence and decide whether release blockers are cleared | UAT and defect retest completed |

The app remains **not ready for production distribution** until the release
blockers in [final release readiness](final-release-readiness.md) are cleared.
This plan does not authorize deployment, production account creation, or
changes to live Firebase data.

## XI. Test cases

The test cases below follow the customer/admin and white-box/black-box
categories in the supplied system-documentation reference. Status reflects the
latest local validation run on 2026-12-07 against the modified worktree; it is
not a pristine baseline commit, production check, or device-test claim.

### Test method and result rules

White-box cases target known decisions, validation branches, state updates,
and error paths in the current implementation. They use Flutter unit/widget
tests and Firestore Emulator Suite rules tests. A “Pass” below means that a
corresponding automated test passed in the documented local test run; it does
not mean production behavior was verified. No statement- or branch-coverage
percentage is claimed because an instrumented coverage report was not used for
this case inventory.

The Flutter suite was rerun on 2026-12-07: 108 tests passed. The Firestore
emulator suite was rerun on 2026-12-07 against local project `demo-aquera`:
23 tests passed. Mobile layout tests exercise 320–360 × 640–800 viewports,
including 1.3× text scale on checkout, cart, order history/details, and admin
screens. These local runs did not deploy changes to a Firebase project.

### Customer white-box test cases

| Test ID | Test case | Objective | Preconditions | Steps | Expected result | Actual result | Status |
|---|---|---|---|---|---|---|---|
| CWB-01 | Registration validation | Reject missing or malformed required fields | Registration screen is open | Submit empty values; then test invalid email/phone and mismatched passwords | Field errors appear and Auth is not called | Corresponding registration widget tests passed | Pass |
| CWB-02 | Valid registration | Accept valid required values with optional address blank | Registration screen is open | Enter valid values and submit | Customer registration proceeds | Registration widget test passed | Pass |
| CWB-03 | Shared validators | Enforce email, password, name, and phone boundaries | Validator unit tests are available | Test valid/invalid values, including `09`, `9`, and `+63` phone forms | Valid mobile input normalizes to `09XXXXXXXXX`; invalid values fail | Validator unit tests passed | Pass |
| CWB-04 | Registration service errors | Map duplicate-email, weak-password, network, and invalid-contact errors | Auth provider uses fake service responses | Exercise each failure branch | User-readable error is returned; invalid phone stops before Auth | Auth provider tests passed | Pass |
| CWB-05 | Google sign-in profile | Create a customer profile and handle user cancellation | Auth provider uses fake Google responses | Return a new identity, then return no identity | New profile has customer role; cancellation creates no profile or error | Auth provider tests passed | Pass |
| CWB-06 | Login and reset feedback | Show safe feedback for login/provider errors and password reset | App starts signed out | Trigger login failure, Google failure, and reset success | Clear feedback appears without revealing account existence | Widget tests passed | Pass |
| CWB-07 | Profile update | Reject invalid name and normalize a valid phone | Customer profile screen is open | Save invalid name, then valid name and `+63` number | Invalid update is blocked; valid phone is normalized | Profile widget tests passed | Pass |
| CWB-08 | Catalog search and filtering | Keep only supported orderable products and match descriptions | Catalog provider has active, archived, and legacy products | Search descriptions and inspect filtered products | Active supported products match; archived/unsupported products are excluded | Product provider tests passed | Pass |
| CWB-09 | Add product to cart | Add an active catalog item | Product list has active and archived items | Add an active item and inspect an archived item | Active item is added; archived item cannot be ordered | Product-list widget tests passed | Pass |
| CWB-10 | Cart boundaries | Enforce the distinct-product limit and remove/clear behavior | Cart provider is initialized | Add three IDs, increment one, add a fourth, remove and clear | Fourth distinct item is rejected; removal and clear update cart state | Cart provider tests passed | Pass |
| CWB-11 | Pickup checkout | Allow pickup while delivery schedules are loading | Cart contains a valid item; schedule stream is pending | Select Pickup and submit valid contact details | Pickup remains available, uses Cash on Pickup, and successful order clears cart | Checkout widget test passed | Pass |
| CWB-12 | Delivery validation and slot | Require delivery details and a valid future slot | Cart and delivery schedules are supplied | Submit without street details, then select an available slot and submit | Invalid address is blocked; valid request includes the slot and Cash on Delivery | Checkout widget tests passed | Pass |
| CWB-13 | Delivery-fee threshold | Apply fee using aggregate refill volume | Delivery checkout is open | Test below three gallons and exactly three gallons | PHP 10 applies below threshold and is waived at three gallons | Checkout widget tests passed | Pass |
| CWB-14 | Container purchase and navigation confirmation | Charge only missing containers and protect checkout navigation | Cart has more refills than owned containers | Decline/confirm container purchase and attempt to leave checkout | Decline preserves cart; confirmation charges missing containers; leaving prompts first | Checkout widget tests passed | Pass |
| CWB-15 | Order failure handling | Preserve customer state when order creation fails | Fake order service returns an error | Submit checkout | Error appears, success does not, and cart is preserved | Checkout widget test passed | Pass |
| CWB-16 | Order snapshot and lifecycle | Preserve purchase-time values and reject invalid transitions | Order model fixtures are available | Round-trip item/container data and attempt transitions | Snapshot remains stable; invalid transition is rejected | Order model tests passed | Pass |
| CWB-17 | Customer route authorization | Prevent signed-out/customer access to admin pages | Signed-out and customer profiles are available | Navigate to admin routes | Admin pages remain inaccessible | Widget tests passed | Pass |
| CWB-18 | Checkout submission navigation | Keep an in-flight order visible until its result is known | Checkout uses a delayed order-service response | Start order submission and invoke Android back before resolving the response | Checkout stays open with wait feedback; successful submission reaches confirmation | Checkout widget regression test passed | Pass |

### Firestore rules white-box test cases

| Test ID | Test case | Objective | Preconditions | Steps | Expected result | Actual result | Status |
|---|---|---|---|---|---|---|---|
| FWB-01 | Profile and product authorization | Protect profile ownership, roles, and catalog writes | Firestore emulator and test fixtures are available | Attempt role elevation and unauthorized product writes/deletion | Protected operations are denied; allowed reads and admin writes work | Rules tests passed in local emulator | Pass |
| FWB-02 | Order integrity | Validate current prices, contacts, containers, and order snapshots | Emulator has catalog and customer fixtures | Submit valid and invalid orders, including multi-product pickup/delivery | Only consistent order creation is accepted | Rules tests passed in local emulator | Pass |
| FWB-03 | Admin lifecycle and cash audit | Require allowed transitions and immutable audit records | Emulator has trusted admin and order fixtures | Attempt valid/invalid transitions, handover cash confirmation, and paid cancellation | Eligible actions are recorded; invalid actions and paid cancellation are denied | Rules tests passed in local emulator | Pass |
| FWB-04 | Delivery capacity and cancellation | Keep bookings and release records atomic | Emulator has future slot fixtures | Book a slot and test pre- and post-dispatch cancellation | Booking updates capacity atomically; only eligible cancellation releases it | Rules tests passed in local emulator | Pass |
| FWB-05 | Catch-all denial | Deny unmatched collection access | Emulator rules are loaded | Attempt access to an unmatched collection | Read/write is denied | Rules test passed in local emulator | Pass |

### Administrator white-box test cases

| Test ID | Test case | Objective | Preconditions | Steps | Expected result | Actual result | Status |
|---|---|---|---|---|---|---|---|
| AWB-01 | Admin route authorization | Restrict admin destinations to authorized profiles | Signed-out, customer, and admin test profiles are available | Open admin routes as each profile | Signed-out/customers cannot access admin pages | Widget tests passed | Pass |
| AWB-02 | Dashboard statistics | Display order and payment metrics from supplied records | Dashboard has order fixtures | Load the dashboard | Counts and payment summaries match the fixtures | Dashboard widget test passed | Pass |
| AWB-03 | Product editor and image upload | Verify product validation, upload consent, and save/error branches | Product page uses fake provider and uploader | Add/edit products; approve/decline image selection; simulate upload/save failures | Invalid data is blocked; errors remain visible; only approved image selection uploads | Product-page widget tests passed | Pass |
| AWB-04 | Delivery schedule recovery | Recover from a schedule-stream error | Provider fails once, then returns an empty schedule | Open schedule page and choose Try again | A safe error and retry control appear; retry loads the empty state | Delivery-slot widget test passed | Pass |
| AWB-05 | Missing admin order | Handle a null order stream | Admin opens a missing order ID | Load the order detail page | “Order not found” is shown | Admin order-detail widget test passed | Pass |
| AWB-06 | Transaction records | Filter records and calculate recognized sales | Transaction page has paid/unpaid and delivered/in-transit fixtures | Load records and filter Unpaid | Only Delivered and Paid records count as recognized sales; filter results match | Transaction widget test passed | Pass |
| AWB-07 | Cash-payment audit display | Show the audit linked to a paid order | Paid order contains a payment-action ID | Expand its payment audit | Amount, confirmation time, and admin UID are displayed | Transaction widget test passed | Pass |

### Customer black-box test cases

| Test ID | Test case | Objective | Preconditions | Steps | Expected result | Actual result | Status |
|---|---|---|---|---|---|---|---|
| BBC-01 | Account access | Navigate login, registration, and password reset | App starts signed out | Open registration, return to login, request password reset | The expected screens and privacy-aware feedback are shown | Widget and registration tests passed | Pass |
| BBC-02 | Browse catalog and add a product | Complete catalog-to-cart interaction | Catalog fixtures contain active and archived products | Browse, open an active product, and add it to cart | Active item is added; archived item is unavailable for ordering | Product-list widget tests passed | Pass |
| BBC-03 | Place pickup order | Complete cash pickup checkout | Cart contains a valid product | Select Pickup, enter valid contact details, and submit | Cash on Pickup is used and successful checkout clears the cart | Checkout widget test passed | Pass |
| BBC-04 | Place delivery order | Complete address and schedule checkout | Cart and future available slot are provided | Select Delivery, enter details, choose a slot, and submit | Valid order includes delivery details, slot, fee calculation, and Cash on Delivery | Checkout widget tests passed | Pass |
| BBC-05 | Manage profile and sign out | Update customer details and end the session | Customer is signed in | Save profile details and choose sign out | Valid updates receive feedback and the signed-out flow appears | Profile and widget tests passed | Pass |
| BBC-06 | Review order history and status | Verify the customer history-to-detail flow and status timeline | Customer test account and controlled order/status streams | Open history, inspect an order, and review its status history | The signed-in customer's order query is used and its current status, details, and history are shown | Customer history/detail widget test passed with controlled service streams; live Firestore E2E was not run | Pass, locally |

### Administrator black-box test cases

| Test ID | Test case | Objective | Preconditions | Steps | Expected result | Actual result | Status |
|---|---|---|---|---|---|---|---|
| BBA-01 | Open the admin dashboard | Verify role-gated navigation and dashboard content | Admin and customer profiles are available | Open the admin route as each profile | Admin sees admin content; customer is denied | Widget tests passed | Pass |
| BBA-02 | Manage products | Add/edit a product and exercise image selection | Admin product page is available | Submit valid/invalid product details; approve or decline image selection | Form feedback is clear and product state follows the action | Product-page widget tests passed | Pass |
| BBA-03 | Manage delivery schedules | Retry a schedule load after a visible error | Schedule page is available | Trigger retry | Schedule list reloads and shows its resulting state | Delivery-slot widget test passed | Pass |
| BBA-04 | Review transactions and payment audit | Filter transactions and expand a paid order's audit | Admin transaction page has payment fixtures | Filter and inspect the paid record | Recognized sales and audit values match the order/action fixture | Transaction widget tests passed | Pass |
| BBA-05 | Open a missing order | Verify the administrator sees a safe not-found state | Admin has a missing order ID | Open its detail page | The page reports that the order was not found | Admin order-detail widget test passed | Pass |

### Functional test cases

| Test ID | Test case | Objective | Preconditions | Steps | Expected result | Actual result | Status |
|---|---|---|---|---|---|---|---|
| FC-01 | Authentication and customer profile | Verify email/Google access, profile creation, validation, and reset feedback | Flutter test fakes are configured | Exercise registration, login, Google sign-in, reset, and profile update paths | Customer account/profile and feedback follow the implemented rules | Covered by passing auth, registration, profile, and widget tests | Pass, locally |
| FC-02 | Catalog and cart | Verify search/filter, orderability, and cart limits | Catalog/provider fixtures are available | Search, add products, change quantities, and exceed distinct-item limit | Only eligible products are orderable; cart behavior follows its limits | Covered by passing provider and widget tests | Pass, locally |
| FC-03 | Cash pickup and delivery checkout | Verify inputs, totals, container charges, slot, and cash method | Checkout test services and slot fixtures are configured | Submit valid/invalid pickup and delivery orders | Required details are enforced; current totals and fulfillment rules are used | Covered by passing checkout and rules tests | Pass, locally |
| FC-04 | Administrator workflows | Verify product/schedule/order/transaction interfaces | Admin test providers are configured | Exercise product editor, schedule retry, order details, transaction records, and authorized order actions | Role restrictions, feedback, and displayed data match fixtures | Covered by passing admin widget tests and Firestore rules tests | Pass, locally |
| FC-05 | Firestore authorization and audit | Verify ownership, role, order, payment, and schedule rules | Firestore emulator is running with test rules | Run the rules test suite | Invalid writes are denied and permitted atomic workflows pass | 22 emulator tests passed | Pass, emulator only |
| FC-06 | Customer order-history screen | Verify customer history-to-detail presentation and status timeline | Flutter widget test uses controlled order and status-history streams | Open history, open an order, and inspect current status, details, and history | The signed-in customer's order query is used; current status and history are displayed | `order_history_page_test.dart` passed with controlled service streams; live Firestore E2E was not run | Pass, locally |

### Non-functional test cases

| Test ID | Test case | Objective | Preconditions | Steps | Expected result | Actual result | Status |
|---|---|---|---|---|---|---|---|
| NFC-01 | Static analysis | Check Dart diagnostics | Flutter SDK and dependencies are available | Run `flutter analyze` | No analyzer issues | No issues found on 2026-11-30 | Pass |
| NFC-02 | Android debug build | Confirm the app compiles for Android debug | Android build tools are available | Run `flutter build apk --debug` | Debug APK is produced | Build succeeded on 2026-11-30; Gradle emitted restricted-method warnings | Pass |
| NFC-03 | Physical-device auth and image selection | Verify platform OAuth, photo-picker consent, and Cloudinary upload on hardware | Physical Android device and approved configuration | Complete Google sign-in and image-selection/upload flows | Flows work on a real device | Blocked: no physical Android device or owner-approved OAuth/Cloudinary configuration was available for this run | Blocked — not run |
| NFC-04 | Performance and load | Measure startup, large catalogs, and concurrent checkout/slot contention | Instrumented test environment, representative data, and agreed thresholds | Run performance/load tests | Agreed performance thresholds are met | Blocked: no instrumented environment, representative load profile, or owner-approved performance thresholds were supplied | Blocked — not run |
| NFC-05 | Accessibility and usability | Review screen reader, contrast, text scaling, and user acceptance | Supported devices, evaluation criteria, and UAT participants | Perform manual accessibility/UAT review | Documented acceptance criteria are met | Blocked: supported-device matrix, acceptance criteria, and UAT participants were not supplied; no formal review was run | Blocked — not run |
| NFC-06 | Production readiness | Verify production Firebase configuration, signing, and smoke tests | Owner-approved production project and protected signing setup | Complete the release checklist | Release blockers are cleared and owner approves deployment | Blocked: production project approval, protected signing setup, and owner release approval are outstanding | Blocked — not ready |

### Additional administrator regression coverage

- `admin_transactions_page_test.dart` verifies payment-state filtering and that
  recognized sales exclude paid orders not yet delivered, and shows the
  immutable cash-payment amount, administrator UID, and timestamp.
- `widget_test.dart` verifies customer profiles cannot open the transaction
  route and authorized administrators can open transaction records from the
  dashboard.
- `test/firestore/rules.test.mjs` verifies a paid order cannot be cancelled
  without the refund workflow.

### Additional customer regression coverage

- `order_history_page_test.dart` verifies the signed-in customer's order query,
  order-detail navigation, delivery details, and status timeline using
  controlled service streams. It does not replace a live Firestore E2E run.

### Test execution boundary

- Flutter tests use fakes for Firebase-facing service boundaries and verify
  customer UI/provider decisions deterministically.
- Firestore rules tests exercise authorization against the local emulator;
  they do not prove that the configured production project has the same rules.
- Expected permission-denied logs are emitted by negative authorization cases;
  the baseline rules suite completed with 22 passes and no failures.
- Manual release checks are separate: Google OAuth in the approved Firebase
  project, physical-device image selection and upload, release signing,
  application ID, production rules/indexes, and owner-approved smoke tests.
- A failed external setup or missing permission must be reported as
  **Blocked/Not run**, not recorded as a pass.

## References (2020–2026)

1. Souppaya, M., Scarfone, K., & Dodson, D. (2022, February). *Secure
   Software Development Framework (SSDF) Version 1.1: Recommendations for
   Mitigating the Risk of Software Vulnerabilities* (NIST SP 800-218).
   National Institute of Standards and Technology.
   https://csrc.nist.gov/pubs/sp/800/218/final
2. International Organization for Standardization & International
   Electrotechnical Commission. (2023). *ISO/IEC 25010:2023 — Systems and
   software engineering: Product quality model* (2nd ed.).
   https://www.iso.org/standard/78176.html
3. World Wide Web Consortium. (2024, December 12). *Web Content Accessibility
   Guidelines (WCAG) 2.2* (W3C Recommendation).
   https://www.w3.org/TR/2024/REC-WCAG22-20241212/
4. Flutter. (2026, May 5). *Testing & debugging*.
   https://docs.flutter.dev/testing
5. Google. (n.d.). *Cloud Firestore transactions and batched writes*.
   Retrieved November 30, 2026, from
   https://firebase.google.com/docs/firestore/manage-data/transactions
6. Google. (n.d.). *Test your Cloud Firestore Security Rules with the Emulator
   Suite*. Retrieved November 30, 2026, from
   https://firebase.google.com/docs/rules/unit-tests
7. Google. (n.d.). *Connect your app to the Cloud Firestore Emulator*.
   Retrieved November 30, 2026, from
   https://firebase.google.com/docs/emulator-suite/connect_firestore
8. Dash Overflow. (2025, August 19). *provider 6.1.5+1* [Dart package
   documentation]. pub.dev. https://pub.dev/packages/provider

The framework sources inform quality, secure-development, accessibility, and
test approaches. The Firebase documentation pages are living, undated
references accessed in 2026. These sources do not constitute a third-party
certification of Aquera.
