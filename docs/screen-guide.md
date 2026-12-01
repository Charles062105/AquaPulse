# VII. User Interface Manual

This section explains how customers and administrators use the AQUÉRA water
refill ordering application. It follows the implemented screens and actions.

**Step 1: Login and Account Access**

When the application opens, users see the login screen. Existing customers and
administrators can sign in with their email and password, or use Google sign-in.
Users can request a password reset from the login screen. New customers can
create an account by entering their name, email, Philippine mobile number, and
password. After authentication, customers are taken to the home page and
administrators with a provisioned administrator account are taken to the admin
dashboard.

**Step 2: Home Page Navigation**

The home page welcomes the signed-in customer and provides a search field,
shortcuts for water refills and home delivery, featured products, and a link to
**My Orders**. Customers can use the bottom navigation bar to open **Home**,
**Products**, **Cart**, **Orders**, or **Profile**. The profile icon in the
app bar also opens the profile page.

**Step 3: Browsing Products and Product Details**

Select **Products** or a product shortcut to open the catalog. Search for water
products or filter by product type and size, including 5-gallon, 1-gallon, and
500 mL products. Product cards show available product information such as its
image, name, description, price, and availability. Open a product to review its
details, choose a quantity, and add it to the cart. Product ratings and reviews
are not part of the current application.

**Step 4: Adding Items to the Cart**

Customers can add products from the catalog or product-details page. Open
**Cart** to change item quantities or remove items. A cart can contain up to
three distinct products. Unavailable products must be removed before checkout.

**Step 5: Reviewing the Cart and Placing an Order**

Select **Proceed to Checkout** from the cart, then choose **Pickup** or
**Delivery**. Enter a contact name and valid Philippine mobile number. For
delivery, select the current service area, Bucana, Davao City, enter a house
number and street, and choose an open future delivery schedule.

For each refill size, select how many matching containers are already
available. If additional containers are needed, checkout displays the
one-time container charge and asks the customer to confirm it. Review the
subtotal, container charges, delivery fee, total, and the cash payment method.
Delivery orders below three gallons include the PHP 10 delivery fee; orders of
three gallons or more do not. Select **Place order** to submit directly. The
application confirms current product availability and prices when submitting.

Payment is cash-only: **Cash on Pickup** or **Cash on Delivery**, depending on
the selected fulfillment method. The customer does not pay online in the
application. After a successful submission, the order confirmation screen
shows the order ID, status, fulfillment method, payment state, and total. Cash
is due at handover, and the order remains unpaid until an administrator records
receipt.

**Step 6: Tracking Orders**

Open **Orders** or **My Orders** to view order history. Customers can filter
orders using **All**, **Pending**, **Confirmed**, **Preparing**, **On Delivery**,
and **Delivered**, then select an order to view its items, total, fulfillment
details, payment state, and status timeline. Order progress can also include
**Ready for Pickup** or **Cancelled**. Status updates are made by an
administrator.

**Step 7: Managing Profile Details**

Open **Profile** to review or update the customer name, phone number, and saved
delivery information. The email address is read-only. Customers can also sign
out from this page.

**Administrator Access and Management**

Administrators sign in with an account whose administrator role has already
been provisioned; customers cannot assign this role to themselves. The admin
dashboard summarizes order activity and provides access to management screens.

From **Manage Orders**, administrators can search and filter orders, review
order details, advance orders through permitted status changes, confirm
delivery, and record cash received at handover. **Transaction Records** shows
payment status, cash method, amounts paid or due, and payment audit
information. Recognized sales include only delivered orders whose payment has
been recorded. In **Manage Products**, administrators can add or edit water
products, prices, availability, and images, and archive or restore products.
In **Delivery Schedules**, they can create future slots and adjust the capacity
or open/closed availability of existing slots; an existing slot's date and time
cannot be changed.

## VIII. Use Case Diagram

The diagram shows the main actors and their interactions with the AQUÉRA
application. Online payment gateways and separate delivery-staff accounts are
not shown because those features are not part of the current system.

```mermaid
flowchart LR
    customer[Customer]
    admin[Administrator]
    firebase[Firebase Authentication and Cloud Firestore]
    cloudinary[Cloudinary image service]

    subgraph aquera["AQUÉRA Water Refill Ordering System"]
        UC1((Register / sign in))
        UC2((Manage profile))
        UC3((Browse and search products))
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

For detailed use-case outcomes and access controls, see the
[system design and test plan](system-design-test-plan.md#use-case-summary).

## IX. Conceptual Framework

The AQUÉRA conceptual framework shows how customer and administrator inputs
move through validated, authorized application processes to produce catalog,
order, payment, and status outputs. The complete input–process–output diagram
and its business-rule constraints are shown below.

![AQUÉRA conceptual framework](images/aquaera-conceptual-framework.svg)

## X. Gantt Chart

The proposed project completion and release-readiness schedule, including
dependencies and readiness gates, is documented in the
[system design and test plan](system-design-test-plan.md#x-gantt-chart).
It is a forward-looking plan, not a record that the listed activities have
been completed.

![AQUÉRA proposed nine-week Gantt chart](images/aquaera-gantt-chart.svg)

## Screen guide

The following inventory documents the purpose of each customer and
administrator screen. Each entry uses the same layout: purpose on the left
and its screenshot on the right.

> **Screenshot status:** Screenshots have not been captured yet. Capture the
> running app and save each image at the path shown in the right column, then
> replace the capture note with `![Screen name](relative/path.png)`.

## Customer screens

| Screen purpose | Screenshot |
| --- | --- |
| **Login** — This page appears when a signed-out user opens the app, allowing customers and administrators to sign in, reset a password, or continue with Google. | Capture needed: `screenshots/customer/login.png` |
| **Registration** — This page appears when a new user chooses to create an account, collecting the contact details and optional address information needed for a customer profile. | Capture needed: `screenshots/customer/register.png` |
| **Home** — This page appears after a customer signs in, welcoming them and providing shortcuts to browse products, find services, and view orders. | Capture needed: `screenshots/customer/home.png` |
| **Products** — This page displays the available product catalog and lets customers search, filter, inspect refills, and add products to the cart. | Capture needed: `screenshots/customer/products.png` |
| **Product details** — This page displays information about a selected product and lets the customer add it to the cart. | Capture needed: `screenshots/customer/product-details.png` |
| **Cart** — This page displays selected products and quantities, lets customers update or remove items, and provides a way to start checkout. | Capture needed: `screenshots/customer/cart.png` |
| **Checkout** — This page collects pickup or delivery details, schedule and container choices, and confirms the cash payment method before the customer places an order. | Capture needed: `screenshots/customer/checkout.png` |
| **Order confirmation** — This page appears after an order is placed, confirming the order and showing its reference and cash due at handover. | Capture needed: `screenshots/customer/order-confirmation.png` |
| **My orders** — This page displays the customer's order history and lets them filter orders by status. | Capture needed: `screenshots/customer/orders.png` |
| **Order details** — This page displays a selected order's items, totals, fulfillment details, payment state, and status timeline. | Capture needed: `screenshots/customer/order-details.png` |
| **My profile** — This page displays the customer's account details and lets them update their name, phone number, and saved delivery information. | Capture needed: `screenshots/customer/profile.png` |

## Administrator screens

| Screen purpose | Screenshot |
| --- | --- |
| **Admin dashboard** — This page appears after an administrator signs in, summarizing current orders and recognized sales and linking to the main administration areas. | Capture needed: `screenshots/admin/dashboard.png` |
| **Orders** — This page displays customer orders and lets administrators search, filter, and select an order for review. | Capture needed: `screenshots/admin/orders.png` |
| **Order management** — This page displays a selected order and provides permitted status updates, delivery confirmation, and cash-received confirmation. | Capture needed: `screenshots/admin/order-management.png` |
| **Transaction records** — This page displays payment records and helps administrators review payment status, cash method, paid or due amounts, and recognized sales. | Capture needed: `screenshots/admin/transactions.png` |
| **Product catalog** — This page displays the product catalog and lets administrators add, edit, archive, restore, and manage product availability and images. | Capture needed: `screenshots/admin/products.png` |
| **Delivery schedules** — This page displays delivery slots and lets administrators create future slots or adjust an existing slot's capacity and booking availability. | Capture needed: `screenshots/admin/delivery-schedules.png` |

## Account and access states

| Screen purpose | Screenshot |
| --- | --- |
| **Loading** — This page appears when the user opens the app, displaying a loading indicator while authentication and the user's profile are checked before navigating to the appropriate interface. | Capture needed: `screenshots/states/loading.png` |
| **Profile recovery** — This page appears when a signed-in user's customer profile is missing, allowing them to create a customer profile or sign out. | Capture needed: `screenshots/states/profile-recovery.png` |
| **Profile unavailable** — This page appears when the app cannot load the user's profile, explaining the issue and offering retry or sign-out actions. | Capture needed: `screenshots/states/profile-unavailable.png` |
| **Access denied** — This page appears when a customer tries to open an administrator-only page, explaining that their account does not have access. | Capture needed: `screenshots/states/access-denied.png` |

## Capture checklist

- Capture the actual running app, not a mockup or a screen from another product.
- Use representative sample data and hide personal or authentication details.
- Keep each screenshot in the matching `screenshots/customer`, `screenshots/admin`,
  or `screenshots/states` folder under `docs`.
- Replace each `Capture needed` note with an image reference, for example:
  `![Login screen](screenshots/customer/login.png)`.
