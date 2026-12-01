import { readFile } from 'node:fs/promises';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  orderBy,
  query,
  runTransaction,
  serverTimestamp,
  setDoc,
  updateDoc,
} from 'firebase/firestore';
import assert from 'node:assert/strict';

const projectId = 'demo-aquera';
const adminUid = 'trusted-admin';
const customerUid = 'customer-1';
const orderId = 'AQ-20270101-abcdefghijklmnopqrst';
let environment;

before(async () => {
  environment = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: await readFile(new URL('../../firestore.rules', import.meta.url), 'utf8'),
    },
  });

});

beforeEach(async () => {
  await environment.clearFirestore();
  await environment.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), `users/${adminUid}`), {
      uid: adminUid,
      role: 'admin',
      email: 'admin@example.com',
    });
    await setDoc(doc(context.firestore(), 'products/water-1'), {
      name: 'Purified water',
      type: 'purified',
      size: '5-gallon',
      description: 'Clean drinking water',
      price: 25,
      containerPrice: 10,
      available: true,
      archived: false,
      imageUrl: '',
    });
    await setDoc(doc(context.firestore(), 'products/water-1-gallon'), {
      name: 'Purified 1 gallon',
      type: 'purified',
      size: '1-gallon',
      description: 'Clean drinking water',
      price: 10,
      containerPrice: 89,
      available: true,
      archived: false,
      imageUrl: '',
    });
    await setDoc(doc(context.firestore(), 'products/water-1-liter'), {
      name: 'Purified 1 liter',
      type: 'purified',
      size: '1-liter',
      volumeMilliGallons: 264,
      description: 'Clean drinking water',
      price: 10,
      available: true,
      archived: false,
      imageUrl: '',
    });
  });
});

after(async () => {
  await environment.cleanup();
});

test('customers cannot elevate their profile role', async () => {
  const db = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();

  await assertFails(
    setDoc(doc(db, `users/${customerUid}`), customerProfile('admin')),
  );
  await assertSucceeds(
    setDoc(doc(db, `users/${customerUid}`), customerProfile('customer')),
  );
  await assertSucceeds(getDoc(doc(db, `users/${customerUid}`)));
  const otherCustomer = environment.authenticatedContext('customer-2', {
    email: 'other@example.com',
  }).firestore();
  await assertFails(getDoc(doc(otherCustomer, `users/${customerUid}`)));
  await assertFails(
    updateDoc(doc(db, `users/${customerUid}`), { role: 'admin' }),
  );
  await assertFails(deleteDoc(doc(db, `users/${customerUid}`)));
});

test('profiles accept optional country and ZIP fields while preserving legacy addresses', async () => {
  const db = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();
  const profileRef = doc(db, `users/${customerUid}`);
  const address = {
    houseNumberStreet: '12 Rizal Street',
    barangay: 'Poblacion',
    city: 'San Pedro',
    province: 'Laguna',
    country: 'Philippines',
    zipCode: '4023',
  };

  await assertSucceeds(
    setDoc(profileRef, {
      ...customerProfile('customer'),
      address,
    }),
  );
  await assertSucceeds(
    updateDoc(profileRef, {
      address: {
        houseNumberStreet: address.houseNumberStreet,
        barangay: address.barangay,
        city: address.city,
        province: address.province,
      },
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(profileRef, {
      address: { ...address, zipCode: '1234567890123' },
      updatedAt: serverTimestamp(),
    }),
  );
});

test('product writes are admin-only and deletion is denied', async () => {
  const customerDb = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();
  const adminDb = environment.authenticatedContext(adminUid).firestore();
  const productRef = doc(customerDb, 'products/water-1');

  await assertSucceeds(getDoc(productRef));
  await assertSucceeds(
    getDocs(query(collection(customerDb, 'products'), orderBy('name'))),
  );
  await assertFails(
    updateDoc(productRef, { price: 30 }),
  );
  await assertFails(updateDoc(productRef, { archived: true }));
  await assertFails(deleteDoc(productRef));
  const adminProductRef = doc(adminDb, 'products/water-1');
  await assertSucceeds(updateDoc(adminProductRef, { price: 30 }));
  await assertSucceeds(updateDoc(adminProductRef, { archived: true }));
  await assertSucceeds(updateDoc(adminProductRef, { archived: false }));
  await assertFails(deleteDoc(doc(adminDb, 'products/water-1')));
  await assertFails(
    getDoc(doc(environment.unauthenticatedContext().firestore(), 'products/water-1')),
  );
});

test('admins can create typed water sizes with derived volume', async () => {
  const adminDb = environment.authenticatedContext(adminUid).firestore();
  await assertSucceeds(
    setDoc(doc(adminDb, 'products/water-new-five-gallon'), {
      name: 'Purified water refill',
      type: 'purified',
      size: '5-gallon',
      volumeMilliGallons: 5000,
      price: 20,
      available: true,
    }),
  );
  await assertSucceeds(
    setDoc(doc(adminDb, 'products/water-custom-size'), {
      name: 'Purified 3 gallon',
      type: 'purified',
      size: '3 gallon',
      volumeMilliGallons: 3000,
      price: 20,
      available: true,
    }),
  );
  await assertFails(
    setDoc(doc(adminDb, 'products/water-wrong-volume'), {
      name: 'Purified five gallon',
      type: 'purified',
      size: '5-gallon',
      volumeMilliGallons: 3000,
      price: 20,
      available: true,
    }),
  );
});

test('custom-size products remain editable with stored volume metadata', async () => {
  await environment.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'products/legacy-custom'), {
      name: 'Legacy 3 gallon refill',
      type: 'purified',
      size: '3-gallon',
      volumeMilliGallons: 3000,
      price: 20,
      available: true,
      archived: false,
    });
  });
  const adminDb = environment.authenticatedContext(adminUid).firestore();
  const legacy = doc(adminDb, 'products/legacy-custom');

  await assertSucceeds(updateDoc(legacy, { price: 25 }));
  await assertSucceeds(updateDoc(legacy, { available: false }));
});

test('customers cannot order archived products', async () => {
  const adminDb = environment.authenticatedContext(adminUid).firestore();
  await assertSucceeds(
    updateDoc(doc(adminDb, 'products/water-1'), { archived: true }),
  );
  const customerDb = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();

  await assertFails(createPickupOrder(customerDb, orderId, 50));
});

test('legacy products without a configured size cannot be ordered', async () => {
  await environment.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'products/water-1'), {
      name: 'Purified water',
      type: 'purified',
      description: 'Clean drinking water',
      price: 25,
      available: true,
      imageUrl: '',
    });
  });
  const customerDb = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();

  await assertFails(createPickupOrder(customerDb, orderId, 50));
});

test('legacy mineral products can only be disabled or archived', async () => {
  await environment.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'products/legacy-mineral'), {
      name: 'Old mineral listing',
      type: 'mineral',
      price: 35,
      available: true,
    });
  });
  const adminDb = environment.authenticatedContext(adminUid).firestore();
  const legacyProduct = doc(adminDb, 'products/legacy-mineral');

  await assertSucceeds(updateDoc(legacyProduct, { archived: true }));
  await assertFails(updateDoc(legacyProduct, { archived: false }));
  await assertFails(updateDoc(legacyProduct, { price: 40 }));
});

test('customer order creation checks current prices and order integrity', async () => {
  const db = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();

  await assertSucceeds(createPickupOrder(db, orderId, 50));
  await assertFails(
    runTransaction(db, async (transaction) => {
      transaction.set(doc(db, 'orders/AQ-20270101-bcdefghijklmnopqrstu'), {
        ...pickupOrder('AQ-20270101-bcdefghijklmnopqrstu'),
        recipientPhone: '',
      });
    }),
  );
  await assertFails(
    runTransaction(db, async (transaction) => {
      transaction.set(doc(db, 'orders/AQ-20270101-cccccccccccccccccccc'), {
        ...pickupOrder('AQ-20270101-cccccccccccccccccccc'),
        recipientName: '',
      });
    }),
  );
  await assertFails(
    createPickupOrder(
      db,
      'AQ-20270101-bcdefghijklmnopqrstu',
      49,
    ),
  );
  await assertFails(
    updateDoc(doc(db, `orders/${orderId}`), { orderStatus: 'Delivered' }),
  );
});

test('orders snapshot and validate new container purchase charges', async () => {
  const db = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();

  await assertSucceeds(createPickupOrder(db, orderId, 60, 1));
  await assertFails(
    createPickupOrder(
      db,
      'AQ-20270101-bcdefghijklmnopqrstu',
      50,
      1,
    ),
  );
  await assertFails(
    createPickupOrder(
      db,
      'AQ-20270101-cdefghijklmnopqrstuv',
      80,
      3,
    ),
  );
});

test('admin status transitions require immutable history and action records', async () => {
  await seedOrder(orderId, 'Pending', 'Pickup', '');
  const db = environment.authenticatedContext(adminUid).firestore();
  const orderRef = doc(db, `orders/${orderId}`);

  await assertFails(updateDoc(orderRef, { orderStatus: 'Confirmed' }));
  await assertFails(
    transitionOrder(db, orderId, 'Pending', 'Delivered'),
  );
  await transitionOrder(db, orderId, 'Pending', 'Confirmed');
  const historyRef = doc(
    db,
    `orders/${orderId}/statusHistory/${transitionId('Pending', 'Confirmed')}`,
  );
  const actionRef = doc(db, `adminActions/${transitionId('Pending', 'Confirmed')}`);
  const customerDb = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();

  await assertSucceeds(getDoc(historyRef));
  await assertFails(
    updateDoc(historyRef, { toStatus: 'Preparing' }),
  );
  await assertFails(deleteDoc(historyRef));
  await assertFails(updateDoc(actionRef, { toStatus: 'Preparing' }));
  await assertFails(deleteDoc(actionRef));
  await assertFails(
    getDoc(doc(
      environment.authenticatedContext('customer-2').firestore(),
      `orders/${orderId}/statusHistory/${transitionId('Pending', 'Confirmed')}`,
    )),
  );
  await assertSucceeds(
    getDoc(doc(db, `adminActions/${transitionId('Pending', 'Confirmed')}`)),
  );
});

test('admins can mark an eligible order delivered with an audit record', async () => {
  await seedOrder(orderId, 'Ready for Pickup', 'Pickup', '');
  const db = environment.authenticatedContext(adminUid).firestore();

  await transitionOrder(db, orderId, 'Ready for Pickup', 'Delivered');
  const deliveredOrder = await getDoc(doc(db, `orders/${orderId}`));
  assert.equal(deliveredOrder.data().orderStatus, 'Delivered');
  await assertSucceeds(
    getDoc(doc(db, `adminActions/${transitionId('Ready for Pickup', 'Delivered')}`)),
  );
});

test('customers can read only their own orders', async () => {
  await seedOrder(orderId, 'Pending', 'Pickup', '');
  const ownerDb = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();
  const otherDb = environment.authenticatedContext('customer-2', {
    email: 'other@example.com',
  }).firestore();
  const adminDb = environment.authenticatedContext(adminUid).firestore();

  await assertSucceeds(getDoc(doc(ownerDb, `orders/${orderId}`)));
  await assertFails(getDoc(doc(otherDb, `orders/${orderId}`)));
  await assertSucceeds(getDoc(doc(adminDb, `orders/${orderId}`)));
  await assertFails(deleteDoc(doc(ownerDb, `orders/${orderId}`)));
});

test('unmatched collections are denied by the catch-all rule', async () => {
  const db = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();

  await assertFails(setDoc(doc(db, 'privateCollection/secret'), { value: 1 }));
  await assertFails(getDoc(doc(db, 'privateCollection/secret')));
});

test('cash payment is confirmed only at handover with an audit record', async () => {
  await seedOrder(orderId, 'Ready for Pickup', 'Pickup', '');
  const db = environment.authenticatedContext(adminUid).firestore();
  const orderRef = doc(db, `orders/${orderId}`);
  const actionId = 'cash-payment-1';
  const actionRef = doc(db, `adminActions/${actionId}`);

  await assertFails(
    updateDoc(orderRef, { paymentStatus: 'Paid', paidAmount: 50 }),
  );
  await runTransaction(db, async (transaction) => {
    await transaction.get(orderRef);
    transaction.update(orderRef, {
      paymentStatus: 'Paid',
      paidAmount: 50,
      lastPaymentActionId: actionId,
    });
    transaction.set(actionRef, {
      actionType: 'cashPayment',
      orderId,
      adminUid,
      amount: 50,
      createdAt: serverTimestamp(),
    });
  });
});

test('paid orders cannot be cancelled without a refund workflow', async () => {
  const paidOrderId = 'AQ-20270101-paidorderabcdefghijkl';
  await seedOrder(paidOrderId, 'Ready for Pickup', 'Pickup', '');
  await environment.withSecurityRulesDisabled(async (context) => {
    await updateDoc(doc(context.firestore(), `orders/${paidOrderId}`), {
      paymentStatus: 'Paid',
      paidAmount: 50,
    });
  });
  const adminDb = environment.authenticatedContext(adminUid).firestore();

  await assertFails(
    transitionOrder(
      adminDb,
      paidOrderId,
      'Ready for Pickup',
      'Cancelled',
    ),
  );

  const unchangedOrder = await getDoc(
    doc(adminDb, `orders/${paidOrderId}`),
  );
  assert.equal(unchangedOrder.data().orderStatus, 'Ready for Pickup');
  assert.equal(unchangedOrder.data().paymentStatus, 'Paid');
});

test('delivery slot booking and pre-dispatch cancellation release are atomic', async () => {
  const slotId = '2099-01-02-09:00';
  await seedDeliverySlot(slotId, 0, 1);
  const customerDb = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();
  await createDeliveryOrder(customerDb, orderId, slotId);
  await assertFails(
    createDeliveryOrder(
      customerDb,
      'AQ-20270101-bcdefghijklmnopqrstu',
      slotId,
    ),
  );
  await assertFails(
    updateDoc(doc(customerDb, `deliverySlots/${slotId}`), { bookedCount: 0 }),
  );

  const adminDb = environment.authenticatedContext(adminUid).firestore();
  const slotRef = doc(adminDb, `deliverySlots/${slotId}`);
  await assertFails(
    updateDoc(slotRef, { lastReleaseOrderId: orderId }),
  );
  await assertFails(
    updateDoc(slotRef, { startsAt: new Date('2099-01-03T09:00:00Z') }),
  );
  await assertFails(updateDoc(slotRef, { capacity: 0 }));
  await assertSucceeds(updateDoc(slotRef, { capacity: 2 }));
  await assertFails(
    setDoc(
      doc(adminDb, `deliverySlotReservations/${orderId}/history/fake-release`),
      {
        action: 'released',
        changedBy: adminUid,
        changedAt: serverTimestamp(),
      },
    ),
  );
  await transitionDeliveryOrder(adminDb, orderId, slotId);
  const releaseHistoryRef = doc(
    adminDb,
    `deliverySlotReservations/${orderId}/history/reservation-release-1`,
  );
  await assertFails(
    updateDoc(releaseHistoryRef, { action: 'forged' }),
  );
  await assertFails(deleteDoc(releaseHistoryRef));
});

test('delivery orders with one- and five-gallon products can reserve a slot', async () => {
  const slotId = '2099-01-05-09:00';
  await seedDeliverySlot(slotId, 0, 4);
  await environment.withSecurityRulesDisabled(async (context) => {
    await updateDoc(doc(context.firestore(), 'products/water-1'), {
      price: 30,
    });
  });

  const db = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();
  const slotRef = doc(db, `deliverySlots/${slotId}`);
  const orderRef = doc(db, `orders/${orderId}`);
  const reservationRef = doc(db, `deliverySlotReservations/${orderId}`);
  await runTransaction(db, async (transaction) => {
    const slot = await transaction.get(slotRef);
    transaction.set(orderRef, {
      ...pickupOrder(orderId),
      items: [
        {
          productId: 'water-1-gallon',
          name: 'Purified 1 gallon',
          size: '1-gallon',
          unitPrice: 10,
          quantity: 1,
          containerQuantity: 0,
          containerUnitPrice: 0,
          containerSubtotal: 0,
          subtotal: 10,
        },
        {
          productId: 'water-1',
          name: 'Purified water',
          size: '5-gallon',
          unitPrice: 30,
          quantity: 1,
          containerQuantity: 0,
          containerUnitPrice: 0,
          containerSubtotal: 0,
          subtotal: 30,
        },
      ],
      fulfillment: 'Delivery',
      deliveryAddress: 'Gwapo ko, Bucana, Davao City',
      deliverySlotId: slotId,
      fee: 0,
      total: 40,
      paymentMethod: 'Cash on Delivery',
    });
    transaction.update(slotRef, {
      bookedCount: slot.data().bookedCount + 1,
      lastReservationOrderId: orderId,
    });
    transaction.set(reservationRef, {
      orderId,
      slotId,
      userId: customerUid,
      active: true,
      createdAt: serverTimestamp(),
    });
  });
});

test('pickup orders with one- and five-gallon products are permitted', async () => {
  await environment.withSecurityRulesDisabled(async (context) => {
    await updateDoc(doc(context.firestore(), 'products/water-1'), {
      price: 30,
    });
  });
  const db = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();
  await setDoc(doc(db, `orders/${orderId}`), {
    ...pickupOrder(orderId),
    items: [
      {
        productId: 'water-1-gallon',
        name: 'Purified 1 gallon',
        size: '1-gallon',
        unitPrice: 10,
        quantity: 1,
        containerQuantity: 0,
        containerUnitPrice: 0,
        containerSubtotal: 0,
        subtotal: 10,
      },
      {
        productId: 'water-1',
        name: 'Purified water',
        size: '5-gallon',
        unitPrice: 30,
        quantity: 1,
        containerQuantity: 0,
        containerUnitPrice: 0,
        containerSubtotal: 0,
        subtotal: 30,
      },
    ],
    total: 40,
  });
});

test('three-product pickup and delivery orders are permitted atomically', async () => {
  const deliveryOrderId = 'AQ-20270101-11111111111111111111';
  const pickupOrderId = 'AQ-20270101-22222222222222222222';
  const slotId = '2099-01-06-09:00';
  await seedDeliverySlot(slotId, 0, 4);

  const db = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();
  const items = [
    {
      productId: 'water-1-gallon',
      name: 'Purified 1 gallon',
      size: '1-gallon',
      unitPrice: 10,
      quantity: 1,
      containerQuantity: 0,
      containerUnitPrice: 0,
      containerSubtotal: 0,
      subtotal: 10,
    },
    {
      productId: 'water-1-liter',
      name: 'Purified 1 liter',
      size: '1-liter',
      unitPrice: 10,
      quantity: 1,
      containerQuantity: 0,
      containerUnitPrice: 0,
      containerSubtotal: 0,
      subtotal: 10,
    },
    {
      productId: 'water-1',
      name: 'Purified water',
      size: '5-gallon',
      unitPrice: 25,
      quantity: 1,
      containerQuantity: 0,
      containerUnitPrice: 0,
      containerSubtotal: 0,
      subtotal: 25,
    },
  ];

  await runTransaction(db, async (transaction) => {
    transaction.set(doc(db, `orders/${pickupOrderId}`), {
      ...pickupOrder(pickupOrderId),
      items,
      total: 45,
    });
  });

  const slotRef = doc(db, `deliverySlots/${slotId}`);
  const orderRef = doc(db, `orders/${deliveryOrderId}`);
  const reservationRef = doc(
    db,
    `deliverySlotReservations/${deliveryOrderId}`,
  );
  await runTransaction(db, async (transaction) => {
    const slot = await transaction.get(slotRef);
    transaction.set(orderRef, {
      ...pickupOrder(deliveryOrderId),
      items,
      fulfillment: 'Delivery',
      deliveryAddress: '12 Sample Street, Bucana, Davao City',
      deliverySlotId: slotId,
      fee: 0,
      total: 45,
      paymentMethod: 'Cash on Delivery',
    });
    transaction.update(slotRef, {
      bookedCount: slot.data().bookedCount + 1,
      lastReservationOrderId: deliveryOrderId,
    });
    transaction.set(reservationRef, {
      orderId: deliveryOrderId,
      slotId,
      userId: customerUid,
      active: true,
      createdAt: serverTimestamp(),
    });
  });
});

test('delivery fee applies below three gallons and is waived at three gallons', async () => {
  const slotId = '2099-01-02-09:00';
  const twoGallonOrderId = `AQ-20270101-${'d'.repeat(20)}`;
  const threeGallonOrderId = `AQ-20270101-${'e'.repeat(20)}`;
  await seedDeliverySlot(slotId, 0, 4);
  const customerDb = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();
  const oneGallonOrder = {
    productId: 'water-1-gallon',
    name: 'Purified 1 gallon',
    size: '1-gallon',
    unitPrice: 10,
    quantity: 2,
  };

  await assertFails(
    createDeliveryOrder(
      customerDb,
      twoGallonOrderId,
      slotId,
      { ...oneGallonOrder, fee: 0 },
    ),
  );
  await assertSucceeds(
    createDeliveryOrder(
      customerDb,
      twoGallonOrderId,
      slotId,
      oneGallonOrder,
    ),
  );
  const twoGallonOrder = await getDoc(
    doc(customerDb, `orders/${twoGallonOrderId}`),
  );
  assert.equal(twoGallonOrder.data().fee, 10);
  assert.equal(twoGallonOrder.data().total, 30);

  await assertSucceeds(
    createDeliveryOrder(
      customerDb,
      threeGallonOrderId,
      slotId,
      { ...oneGallonOrder, quantity: 3 },
    ),
  );
  const threeGallonOrder = await getDoc(
    doc(customerDb, `orders/${threeGallonOrderId}`),
  );
  assert.equal(threeGallonOrder.data().fee, 0);
  assert.equal(threeGallonOrder.data().total, 30);
});

test('customer delivery fees use typed size volume metadata', async () => {
  const slotId = '2099-01-04-09:00';
  const id = `AQ-20270101-${'f'.repeat(20)}`;
  await seedDeliverySlot(slotId, 0, 4);
  await environment.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'products/water-3-gallon'), {
      name: 'Purified 3 gallon',
      type: 'purified',
      size: '3 gallon',
      volumeMilliGallons: 3000,
      price: 20,
      available: true,
      archived: false,
    });
  });
  const customerDb = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();

  await assertSucceeds(
    createDeliveryOrder(customerDb, id, slotId, {
      productId: 'water-3-gallon',
      name: 'Purified 3 gallon',
      size: '3 gallon',
      unitPrice: 20,
      quantity: 2,
      volumeMilliGallons: 3000,
    }),
  );
  const order = await getDoc(doc(customerDb, `orders/${id}`));
  assert.equal(order.data().fee, 0);
});

test('cancellation after dispatch does not release delivery capacity', async () => {
  const orderForDelivery = 'AQ-20270101-bcdefghijklmnopqrstu';
  const slotId = '2099-01-03-09:00';
  await seedDeliverySlot(slotId, 0, 4);
  const customerDb = environment.authenticatedContext(customerUid, {
    email: 'customer@example.com',
  }).firestore();
  await createDeliveryOrder(customerDb, orderForDelivery, slotId);
  await assertFails(
    updateDoc(doc(customerDb, `deliverySlots/${slotId}`), {
      bookedCount: 2,
      lastReservationOrderId: orderForDelivery,
    }),
  );

  const adminDb = environment.authenticatedContext(adminUid).firestore();
  await transitionOrder(adminDb, orderForDelivery, 'Pending', 'Confirmed');
  await transitionOrder(adminDb, orderForDelivery, 'Confirmed', 'Preparing');
  await transitionOrder(adminDb, orderForDelivery, 'Preparing', 'On Delivery');
  await transitionOrder(adminDb, orderForDelivery, 'On Delivery', 'Cancelled');

  const slot = await getDoc(doc(adminDb, `deliverySlots/${slotId}`));
  const reservation = await getDoc(
    doc(adminDb, `deliverySlotReservations/${orderForDelivery}`),
  );
  assert.equal(slot.data().bookedCount, 1);
  assert.equal(reservation.data().active, true);
});
function customerProfile(role) {
  return {
    uid: customerUid,
    name: 'Maria Customer',
    email: 'customer@example.com',
    phone: '09171234567',
    role,
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  };
}

function pickupOrder(id, containerQuantity = 0) {
  return {
    userId: customerUid,
    items: [
      {
        productId: 'water-1',
        name: 'Purified water',
        size: '5-gallon',
        unitPrice: 25,
        quantity: 2,
        containerQuantity,
        containerUnitPrice: containerQuantity == 0 ? 0 : 10,
        containerSubtotal: containerQuantity * 10,
        subtotal: 50 + containerQuantity * 10,
      },
    ],
    fulfillment: 'Pickup',
    deliveryAddress: '',
    recipientName: 'Maria Customer',
    recipientPhone: '09171234567',
    deliverySlotId: '',
    fee: 0,
    total: 50,
    paymentMethod: 'Cash on Pickup',
    orderStatus: 'Pending',
    paymentStatus: 'Unpaid',
    paidAmount: 0,
    createdAt: serverTimestamp(),
  };
}

async function createPickupOrder(db, id, total, containerQuantity = 0) {
  return runTransaction(db, async (transaction) => {
    transaction.set(doc(db, `orders/${id}`), {
      ...pickupOrder(id, containerQuantity),
      total,
    });
  });
}

async function seedOrder(id, status, fulfillment, slotId) {
  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, `orders/${id}`), {
      ...pickupOrder(id),
      fulfillment,
      deliverySlotId: slotId,
      fee: 0,
      total: 50,
      paymentMethod: fulfillment === 'Delivery'
        ? 'Cash on Delivery'
        : 'Cash on Pickup',
      orderStatus: status,
    });
  });
}

async function seedDeliverySlot(slotId, bookedCount, capacity = 4) {
  const date = slotId.slice(0, 10);
  const time = slotId.slice(11);
  await environment.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), `deliverySlots/${slotId}`), {
      date,
      time,
      startsAt: new Date(`${date}T${time}:00Z`),
      capacity,
      bookedCount,
      open: true,
    });
  });
}

async function createDeliveryOrder(
  db,
  id,
  slotId,
  options = {},
) {
  const {
    productId = 'water-1',
    name = 'Purified water',
    size = '5-gallon',
    unitPrice = 25,
    quantity = 2,
    volumeMilliGallons,
    fee: feeOverride,
  } = options;
  const volumePerUnit = volumeMilliGallons ?? ({
    '5-gallon': 5000,
    '1-gallon': 1000,
    '500-ml': 132,
  }[size] ?? 0);
  const fee =
    feeOverride ??
    (volumePerUnit * quantity < 3000 ? 10 : 0);
  const subtotal = unitPrice * quantity;
  const slotRef = doc(db, `deliverySlots/${slotId}`);
  const orderRef = doc(db, `orders/${id}`);
  const reservationRef = doc(db, `deliverySlotReservations/${id}`);
  await runTransaction(db, async (transaction) => {
    const slot = await transaction.get(slotRef);
    transaction.set(orderRef, {
      ...pickupOrder(id),
      items: [
        {
          productId,
          name,
          size,
          unitPrice,
          quantity,
          containerQuantity: 0,
          containerUnitPrice: 0,
          containerSubtotal: 0,
          subtotal,
        },
      ],
      fulfillment: 'Delivery',
      deliveryAddress: '12 Main St, San Isidro',
      recipientName: 'Maria Customer',
      recipientPhone: '09171234567',
      deliverySlotId: slotId,
      fee,
      total: subtotal + fee,
      paymentMethod: 'Cash on Delivery',
    });
    transaction.update(slotRef, {
      bookedCount: slot.data().bookedCount + 1,
      lastReservationOrderId: id,
    });
    transaction.set(reservationRef, {
      orderId: id,
      slotId,
      userId: customerUid,
      active: true,
      createdAt: serverTimestamp(),
    });
  });
}

async function transitionOrder(
  db,
  id,
  fromStatus,
  toStatus,
) {
  const historyId = transitionId(fromStatus, toStatus);
  const actionId = historyId;
  const orderRef = doc(db, `orders/${id}`);
  const historyRef = doc(db, `orders/${id}/statusHistory/${historyId}`);
  const actionRef = doc(db, `adminActions/${actionId}`);

  await runTransaction(db, async (transaction) => {
    await transaction.get(orderRef);
    transaction.update(orderRef, {
      orderStatus: toStatus,
      lastStatusHistoryId: historyId,
      lastAdminActionId: actionId,
    });
    transaction.set(historyRef, {
      fromStatus,
      toStatus,
      changedBy: adminUid,
      changedAt: serverTimestamp(),
    });
    const action = {
      actionType: 'orderStatus',
      orderId: id,
      adminUid,
      fromStatus,
      toStatus,
      createdAt: serverTimestamp(),
    };
    transaction.set(actionRef, action);
  });
}

function transitionId(fromStatus, toStatus) {
  const readable = `${fromStatus}-${toStatus}`.toLowerCase().replaceAll(' ', '-');
  return `transition-${readable}`;
}

async function transitionDeliveryOrder(db, id, slotId) {
  const historyId = 'status-change-cancel';
  const actionId = 'admin-action-cancel';
  const reservationHistoryId = 'reservation-release-1';
  const orderRef = doc(db, `orders/${id}`);
  const reservationRef = doc(db, `deliverySlotReservations/${id}`);
  const slotRef = doc(db, `deliverySlots/${slotId}`);

  await runTransaction(db, async (transaction) => {
    const reservation = await transaction.get(reservationRef);
    const slot = await transaction.get(slotRef);
    await transaction.get(orderRef);
    transaction.update(orderRef, {
      orderStatus: 'Cancelled',
      lastStatusHistoryId: historyId,
      lastAdminActionId: actionId,
    });
    transaction.set(doc(db, `orders/${id}/statusHistory/${historyId}`), {
      fromStatus: 'Pending',
      toStatus: 'Cancelled',
      changedBy: adminUid,
      changedAt: serverTimestamp(),
    });
    transaction.set(doc(db, `adminActions/${actionId}`), {
      actionType: 'orderStatus',
      orderId: id,
      adminUid,
      fromStatus: 'Pending',
      toStatus: 'Cancelled',
      createdAt: serverTimestamp(),
    });
    transaction.update(reservationRef, {
      active: false,
      releasedAt: serverTimestamp(),
      releasedBy: adminUid,
      lastHistoryId: reservationHistoryId,
    });
    transaction.set(
      doc(
        db,
        `deliverySlotReservations/${id}/history/${reservationHistoryId}`,
      ),
      {
        action: 'released',
        changedBy: adminUid,
        changedAt: serverTimestamp(),
      },
    );
    transaction.update(slotRef, {
      bookedCount: slot.data().bookedCount - 1,
      lastReleaseOrderId: id,
    });
    if (reservation.data().active !== true) {
      throw new Error('Expected an active slot reservation.');
    }
  });
}
