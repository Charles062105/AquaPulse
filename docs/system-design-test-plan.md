# System design and customer white-box test plan

**Baseline date:** 2026-11-25  
**Project:** Aquera purified-water refill ordering system  
**Status:** Describes the implementation and locally verifiable scope. It is
not a production approval or a claim that every planned activity is complete.

## 1. Scope and assumptions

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

## 2. Use case diagram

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
| Customer | Place pickup order | Cash on Pickup; no delivery address or slot reservation |
| Customer | Place delivery order | Requires recipient/address details and a valid open future slot; applies the five-gallon fee rule |
| Customer | Track own orders | Reads only the customer's order history and status |
| Administrator | Manage products | Add/edit, set availability, and archive/restore; records are not deleted |
| Administrator | Manage delivery schedules | Configure capacity and availability while preserving booking integrity |
| Administrator | Process orders and cash payments | Apply allowed status transitions and record cash received with audit history |
| Administrator | Confirm delivery | Review order details, confirm handover, and save the audited status transition |
| Administrator | Review transaction records | Search/filter orders by payment state, inspect cash-payment audit details, and recognize sales only when Delivered and Paid |
| Firebase Authentication / Cloud Firestore | Support application workflows | Authenticate users and enforce the data authorization boundary |
| Cloudinary | Store product images | Image upload is used by administrator product management |

## 3. Conceptual framework

The framework uses an Input–Process–Output model with validation, authorization,
and feedback as controls around every operation.

```mermaid
flowchart LR
    subgraph inputs["Inputs"]
        I1[Customer identity and profile]
        I2[Catalog products and current prices]
        I3[Cart quantities and container ownership]
        I4[Fulfillment, address, recipient, and slot]
        I5[Administrator actions and cash confirmation]
    end

    subgraph controls["Controls"]
        C1[Field and business-rule validation]
        C2[Authentication and role authorization]
        C3[Firestore security rules]
        C4[Transaction and audit requirements]
    end

    subgraph process["Aquera processes"]
        P1[Authenticate and load profile]
        P2[Filter and present orderable catalog]
        P3[Calculate refill, container, fee, and total]
        P4[Recheck prices and reserve delivery capacity atomically]
        P5[Record order snapshots and status history]
        P6[Process authorized administration]
    end

    subgraph outputs["Outputs"]
        O1[Customer catalog and cart]
        O2[Validated order and confirmation reference]
        O3[Order status and history]
        O4[Capacity and immutable administrative records]
        O5[Clear success, error, and retry feedback]
    end

    I1 --> P1
    I2 --> P2
    I3 --> P3
    I4 --> P3
    I5 --> P6
    C1 -. applies to .-> P1
    C1 -. applies to .-> P3
    C2 -. protects .-> P1
    C2 -. protects .-> P6
    C3 -. authorizes .-> P4
    C3 -. authorizes .-> P6
    C4 -. protects .-> P4
    C4 -. protects .-> P5
    P1 --> O1
    P2 --> O1
    P3 --> P4
    P4 --> O2
    P5 --> O3
    P6 --> O4
    P1 --> O5
    P4 --> O5
    P6 --> O5
```

### Business-rule constraints represented

- Product availability, archived state, supported size, and current price are
  checked again when the order is committed; client-calculated prices are not
  authoritative.
- Container purchase counts are explicit. New matching containers are charged
  only when the customer does not already have enough.
- Pickup has no delivery fee. Delivery below three gallons incurs PHP 10;
  delivery at three gallons or more has no delivery fee. Volume is aggregated
  across order lines; a 500 mL bottle contributes approximately 0.132 gallons.
- Delivery requires a valid recipient phone, delivery address, and future
  open slot with capacity. Order creation and reservation are atomic.
- Orders preserve item, size, price, container, and total snapshots.
- Sales are counted only for orders that are both Delivered and Paid.
- Paid orders cannot be cancelled until a refund/reversal and audit workflow
  exists; the current service and Firestore rules block that transition.
- Customer registration cannot grant administrator privileges.

## 4. Proposed Gantt chart

This is a forward-looking eight-week completion plan, starting 2026-11-30.
Dates are provisional and require agreement from the project owner. Production
activities are gated on approved Firebase staging/production configuration,
administrator provisioning, and release signing.

```mermaid
gantt
    title Proposed Aquera completion and release-readiness plan
    dateFormat YYYY-MM-DD
    axisFormat %b %d
    excludes weekends

    section Scope and design
    Confirm acceptance criteria and owners       :a1, 2026-11-30, 5d
    Approve test matrix and release scope         :a2, after a1, 5d

    section Implementation and verification
    Close agreed in-scope gaps                    :b1, 2026-12-07, 10d
    Complete customer white-box and widget tests  :b2, 2026-12-07, 10d
    Verify Firestore rules in isolated staging   :b3, 2026-12-14, 10d

    section Device and release readiness
    Physical-device auth and image-picker QA       :c1, 2026-12-21, 10d
    Configure approved app ID and release signing :c2, 2027-01-04, 10d
    Verify Firebase/OAuth and production checklist :c3, 2027-01-04, 10d

    section Acceptance
    Customer/admin UAT and defect retest           :d1, 2027-01-18, 5d
    Owner review and release decision              :d2, after d1, 5d
```

The app remains **not ready for production distribution** until the release
blockers in [final release readiness](final-release-readiness.md) are cleared.
This plan does not authorize deployment, production account creation, or
changes to live Firebase data.

## 5. Customer white-box test cases

### Test method and result rules

White-box cases target known decisions, validation branches, state updates,
and error paths in the current implementation. They use Flutter unit/widget
tests and Firestore Emulator Suite rules tests. A “Pass” below means that a
corresponding automated test passed in the documented local test run; it does
not mean production behavior was verified. No statement- or branch-coverage
percentage is claimed because an instrumented coverage report was not used for
this case inventory.

The Flutter suite was rerun on 2026-11-25: 66 tests passed. The Firestore
emulator suite was rerun on 2026-11-25: 17 tests passed.

| ID | Internal path / decision under test | Test input or setup | Expected result | Existing automated evidence | Status |
|---|---|---|---|---|---|
| CWB-01 | Registration required-field validation | Submit an empty registration form | Field errors are shown; Auth is not called | `register_page_test.dart` — empty required fields | Pass |
| CWB-02 | Registration invalid email, phone, and confirmation branches | Enter malformed email/phone and mismatched passwords | Each invalid field is identified; Auth is not called | `register_page_test.dart` — invalid email, phone, and mismatched passwords | Pass |
| CWB-03 | Valid registration form branch | Enter valid required values and leave optional address blank | Auth receives normalized email; submit enters loading state | `register_page_test.dart` — optional address can be left blank | Pass |
| CWB-04 | Email and password validator boundaries | Valid/invalid email, required text, password length/content, confirmation | Validators return null only for valid inputs | `validators_test.dart` — validator group | Pass |
| CWB-05 | Philippine phone normalization | Test `09`, `9`, and `+63` forms plus invalid prefix/length | Valid forms normalize to `09XXXXXXXXX`; invalid forms fail | `validators_test.dart` — mobile normalization | Pass |
| CWB-06 | Registration error mapping | Simulate duplicate email, weak password, network failure, and invalid phone | User-readable error is exposed; invalid phone stops before Auth call | `auth_provider_test.dart` — registration error and invalid-contact cases | Pass |
| CWB-07 | Google sign-in profile branch | Return a new Google identity | A customer profile is created with identity data and customer role | `auth_provider_test.dart` — Google creates a customer profile | Pass |
| CWB-08 | Google cancellation branch | Google gateway returns no user | Operation returns false without an error or profile write | `auth_provider_test.dart` — cancelling Google sign-in | Pass |
| CWB-09 | Profile validation failure branch | Save a name containing disallowed characters | Validation feedback appears; profile service is not called | `profile_page_test.dart` — profile rejects an invalid name | Pass |
| CWB-10 | Profile successful update and phone normalization | Save valid name and `+63` phone | Profile service receives normalized phone and success feedback appears | `profile_page_test.dart` — profile save normalizes phone | Pass |
| CWB-11 | Customer product search path | Search a product description rather than its name | Matching product remains in the customer results | `product_provider_test.dart` — search matches descriptions | Pass |
| CWB-12 | Catalog archive/type filtering branches | Include active purified, archived, and unsupported mineral products | Only supported active purified products are customer-orderable | `product_provider_test.dart` — archive and legacy product cases | Pass |
| CWB-13 | Product add-to-cart UI path | Add an active product from the customer list | Cart quantity increments and success feedback appears | `product_list_page_test.dart` — active product add | Pass |
| CWB-14 | Cart distinct-product boundary | Add three distinct IDs, increment one, then add a fourth | Existing line increments; fourth distinct line is rejected | `cart_provider_test.dart` — distinct ID limit | Pass |
| CWB-15 | Cart removal/clear state branches | Set quantity to zero, then clear remaining lines | Zero-quantity line is removed; cart becomes empty | `cart_provider_test.dart` — removal and clear | Pass |
| CWB-16 | Pickup while delivery slots are loading | Select Pickup with a pending slot stream | Pickup remains enabled, uses Cash on Pickup, and clears cart after success | `checkout_page_test.dart` — pickup while schedules load | Pass |
| CWB-17 | Delivery required-address validation | Select Delivery and submit with the street field blank | Inline validation appears and no order is created | `checkout_page_test.dart` — delivery requires street details | Pass |
| CWB-18 | Valid delivery slot and delivery payment branch | Select a future available slot, provide details, use existing container | Cash on Delivery and slot ID are passed; successful order clears cart | `checkout_page_test.dart` — delivery selects a real slot | Pass |
| CWB-19 | Delivery fee below three-gallon threshold | Select one-gallon delivery below the minimum volume | PHP 10 fee is displayed and included in total | `checkout_page_test.dart` — delivery below three gallons | Pass |
| CWB-20 | Aggregated delivery volume at three-gallon threshold | Order three one-gallon refills for delivery | Delivery fee is waived at exactly three gallons | `checkout_page_test.dart` — three one-gallon threshold case | Pass |
| CWB-21 | Missing-container decision branches | Order more refills than existing containers; first go back, then confirm | Back preserves the cart; confirmation charges only missing containers | `checkout_page_test.dart` — missing containers require confirmation | Pass |
| CWB-22 | Checkout route-pop guard | Attempt to leave checkout with cart contents | Confirmation is shown; staying retains the cart | `checkout_page_test.dart` — leaving checkout asks for confirmation | Pass |
| CWB-23 | Order-service failure branch | Make order service return a slot/full error | Error feedback is shown, success is not shown, and cart is preserved | `checkout_page_test.dart` — order failure preserves cart | Pass |
| CWB-24 | Customer order snapshot and lifecycle branches | Round-trip item/container snapshot and test valid/invalid transitions | Historical values remain stable; invalid transitions are rejected | `order_model_test.dart` — snapshots and lifecycle | Pass |
| CWB-25 | Customer route authorization | As signed-out and customer profiles, open admin routes | Admin screens remain inaccessible | `widget_test.dart` — signed-out/customer admin-route cases | Pass |
| CWB-26 | Firestore role and product authorization | Attempt customer role elevation, product write, and product delete | Protected writes fail; permitted customer profile/catalog reads succeed | `test/firestore/rules.test.mjs` — role and product rules | Pass in local rules suite (2026-11-25) |
| CWB-27 | Firestore order price and snapshot controls | Submit a valid order, wrong-price order, and invalid container charge | Current-price and container rules accept only consistent order data | `test/firestore/rules.test.mjs` — order price/container cases | Pass in local rules suite (2026-11-25) |
| CWB-28 | Firestore paid-order cancellation guard | Attempt an audited cancellation for an order already marked Paid | Rules reject cancellation and preserve the paid order status | `test/firestore/rules.test.mjs` — paid orders cannot be cancelled without a refund workflow | Pass in local rules suite (2026-11-25) |

### Additional administrator regression coverage

- `admin_transactions_page_test.dart` verifies payment-state filtering and that
  recognized sales exclude paid orders not yet delivered, and shows the
  immutable cash-payment amount, administrator UID, and timestamp.
- `widget_test.dart` verifies customer profiles cannot open the transaction
  route and authorized administrators can open transaction records from the
  dashboard.
- `test/firestore/rules.test.mjs` verifies a paid order cannot be cancelled
  without the refund workflow.

### Test execution boundary

- Flutter tests use fakes for Firebase-facing service boundaries and verify
  customer UI/provider decisions deterministically.
- Firestore rules tests exercise authorization against the local emulator;
  they do not prove that the configured production project has the same rules.
- Manual release checks are separate: Google OAuth in the approved Firebase
  project, physical-device image selection and upload, release signing,
  application ID, production rules/indexes, and owner-approved smoke tests.
- A failed external setup or missing permission must be reported as
  **Blocked/Not run**, not recorded as a pass.

## 6. References (2022–2026)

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
   Retrieved November 25, 2026, from
   https://firebase.google.com/docs/firestore/manage-data/transactions
6. Google. (n.d.). *Test your Cloud Firestore Security Rules with the Emulator
   Suite*. Retrieved November 25, 2026, from
   https://firebase.google.com/docs/rules/unit-tests
7. Google. (n.d.). *Connect your app to the Cloud Firestore Emulator*.
   Retrieved November 25, 2026, from
   https://firebase.google.com/docs/emulator-suite/connect_firestore
8. Dash Overflow. (2025, August 19). *provider 6.1.5+1* [Dart package
   documentation]. pub.dev. https://pub.dev/packages/provider

The framework sources inform quality, secure-development, accessibility, and
test approaches. The Firebase documentation pages are living, undated
references accessed in 2026. These sources do not constitute a third-party
certification of Aquera.
