// Loads data/food_items.json into the localized nutrition database.
// An item without a confirmed standard portion is skipped, not guessed.
import { readFileSync } from 'node:fs';
import { connect } from './db.js';

const items = JSON.parse(readFileSync(new URL('../data/food_items.json', import.meta.url), 'utf8'));
const { client, db } = await connect(process.env.MONGODB_URI, process.env.DB_NAME ?? 'nutrilens');
let loaded = 0;
try {
  for (const { source, ...item } of items) {
    if (item.standard_portion_g === null) {
      console.log(`skipped, portion not confirmed: ${item.name}`);
      continue;
    }
    await db.collection('food_items').replaceOne({ food_id: item.food_id }, item, { upsert: true });
    loaded += 1;
  }
} finally {
  await client.close();
}
console.log(`loaded: ${loaded}`);
