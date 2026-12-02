import { MongoClient } from 'mongodb';

// The eight entities of Table 3.17, with the fields of the ERD (Figure 4.12).
const s = { bsonType: 'string' };
const n = { bsonType: 'number' };
const d = { bsonType: 'date' };
const b = { bsonType: 'bool' };
const list = { bsonType: 'array', items: s };
const entities = {
  users: { user_id: s, name: s, email: s, password_hash: s, created_at: d },
  health_profiles: { profile_id: s, user_id: s, age: n, gender: s, height_cm: n, weight_kg: n, health_conditions: list, dietary_preferences: s, goal: s },
  food_items: { food_id: s, name: s, category: s, standard_portion_g: n, calories_per_100g: n, protein_per_100g: n, carbs_per_100g: n, fat_per_100g: n },
  food_images: { image_id: s, user_id: s, file_path: s, predicted_label: s, confidence: n, captured_at: d },
  meal_logs: { log_id: s, user_id: s, log_date: s, total_calories: n },
  meal_entries: { entry_id: s, log_id: s, food_id: s, image_id: s, meal_type: s, portion_grams: n, calories: n, protein_g: n, carbs_g: n, fat_g: n },
  recommendations: { rec_id: s, user_id: s, message: s, category: s, created_at: d },
  alerts: { alert_id: s, user_id: s, alert_type: s, message: s, severity: s, is_read: b, created_at: d },
};
// An image has no label until recognition has run; a meal entry may have no image.
const optional = { food_images: ['predicted_label', 'confidence'], meal_entries: ['image_id'] };

export async function connect(uri, dbName) {
  const client = await new MongoClient(uri, { serverSelectionTimeoutMS: 5000 }).connect();
  const db = client.db(dbName);
  const existing = new Set((await db.listCollections({}, { nameOnly: true }).toArray()).map((c) => c.name));
  for (const [name, properties] of Object.entries(entities)) {
    const required = Object.keys(properties).filter((f) => !optional[name]?.includes(f));
    const validator = { $jsonSchema: { bsonType: 'object', required, properties } };
    if (existing.has(name)) await db.command({ collMod: name, validator });
    else await db.createCollection(name, { validator });
    await db.collection(name).createIndex({ [Object.keys(properties)[0]]: 1 }, { unique: true });
  }
  await db.collection('users').createIndex({ email: 1 }, { unique: true });
  await db.collection('health_profiles').createIndex({ user_id: 1 }, { unique: true });
  await db.collection('meal_logs').createIndex({ user_id: 1, log_date: 1 }, { unique: true });
  return { client, db };
}
