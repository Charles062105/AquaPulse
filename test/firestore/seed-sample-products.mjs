import { readFile } from 'node:fs/promises';
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import {
  collection,
  doc,
  getDoc,
  getDocs,
  limit,
  query,
  writeBatch,
} from 'firebase/firestore';

const projectId = 'demo-aquera';
const imageSources = [
  {
    id: 'sample-purified-water-5-gallon',
    name: 'Purified Water Refill - 5 Gallon',
    type: 'purified',
    size: '5-gallon',
    description: 'Sample 5-gallon purified water refill. Image is illustrative.',
    price: 30,
    containerPrice: 170,
    imageUrl:
      'https://images.unsplash.com/photo-1602143407151-7111542de6e8?auto=format&fit=crop&w=1200&q=85',
  },
  {
    id: 'sample-purified-water-1-gallon',
    name: 'Purified Water Refill - 1 Gallon',
    type: 'purified',
    size: '1-gallon',
    description: 'Sample 1-gallon purified water refill. Image is illustrative.',
    price: 10,
    containerPrice: 55,
    imageUrl:
      'https://images.unsplash.com/photo-1548839140-29a749e1cf4d?auto=format&fit=crop&w=1200&q=85',
  },
  {
    id: 'sample-purified-water-500-ml',
    name: 'Purified Water Bottle - 500 mL',
    type: 'purified',
    size: '500-ml',
    description:
      'Sample 500 mL purified water bottle. Image is illustrative.',
    price: 5,
    containerPrice: 10,
    imageUrl:
      'https://images.unsplash.com/photo-1523362628745-0c100150b504?auto=format&fit=crop&w=1200&q=85',
  },
];

const environment = await initializeTestEnvironment({
  projectId,
  firestore: {
    host: '127.0.0.1',
    port: 8080,
    rules: await readFile(
      new URL('../../firestore.rules', import.meta.url),
      'utf8',
    ),
  },
});

try {
  await environment.withSecurityRulesDisabled(async (context) => {
    await getDocs(query(collection(context.firestore(), 'products'), limit(1)));
  });

  await environment.withSecurityRulesDisabled(async (context) => {
    const batch = writeBatch(context.firestore());
    for (const { id, ...product } of imageSources) {
      batch.set(doc(context.firestore(), 'products', id), {
        ...product,
        available: true,
        archived: false,
      });
    }
    await batch.commit();
  });

  const customerDb = environment.authenticatedContext('seed-customer').firestore();
  for (const product of imageSources) {
    const snapshot = await getDoc(
      doc(customerDb, 'products', product.id),
    );
    const seededProduct = snapshot.data();
    if (
      !snapshot.exists() ||
      seededProduct?.price !== product.price ||
      seededProduct?.containerPrice !== product.containerPrice ||
      seededProduct?.available !== true
    ) {
      throw new Error(`Seed verification failed for ${product.id}.`);
    }
  }

  console.log(
    `Seeded and verified ${imageSources.length} sample products in the ${projectId} Firestore emulator.`,
  );
  for (const product of imageSources) {
    console.log(
      `${product.name} (${product.size}): refill PHP ${product.price.toFixed(2)}, new-container add-on PHP ${product.containerPrice.toFixed(2)}; ${product.imageUrl}`,
    );
  }
} finally {
  await environment.cleanup();
}
