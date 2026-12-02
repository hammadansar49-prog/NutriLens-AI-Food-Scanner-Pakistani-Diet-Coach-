// Loads data/food_items.json into the localized nutrition database.
// An item without a confirmed standard portion is skipped, not guessed.
import { readFileSync } from 'node:fs';
import { check, connect } from './db.js';

const items = JSON.parse(readFileSync(new URL('../data/food_items.json', import.meta.url), 'utf8'));
const db = connect(process.env.FIREBASE_PROJECT_ID);
let loaded = 0;
try {
  for (const { source, ...item } of items) {
    if (item.standard_portion_g === null) {
      console.log(`skipped, portion not confirmed: ${item.name}`);
      continue;
    }
    await db.collection('food_items').doc(item.food_id).set(check('food_items', item));
    loaded += 1;
  }
} finally {
  await db.terminate();
}
console.log(`loaded: ${loaded}`);
