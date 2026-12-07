import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

// The eight entities of Table 3.17, with the fields of the ERD (Figure 4.12).
// Firestore has no schema of its own, so every write goes through check().
const s = (v) => typeof v === 'string';
const n = (v) => typeof v === 'number' && Number.isFinite(v);
const d = (v) => v instanceof Date;
const b = (v) => typeof v === 'boolean';
const list = (v) => Array.isArray(v) && v.every(s);
const entities = {
  users: { user_id: s, name: s, email: s, password_hash: s, created_at: d, photo_path: s },
  health_profiles: { profile_id: s, user_id: s, age: n, gender: s, height_cm: n, weight_kg: n, health_conditions: list, dietary_preferences: s, goal: s },
  food_items: { food_id: s, name: s, category: s, standard_portion_g: n, calories_per_100g: n, protein_per_100g: n, carbs_per_100g: n, fat_per_100g: n },
  food_images: { image_id: s, user_id: s, file_path: s, predicted_label: s, confidence: n, captured_at: d },
  meal_logs: { log_id: s, user_id: s, log_date: s, total_calories: n },
  meal_entries: { entry_id: s, log_id: s, food_id: s, image_id: s, meal_type: s, portion_grams: n, calories: n, protein_g: n, carbs_g: n, fat_g: n },
  recommendations: { rec_id: s, user_id: s, message: s, category: s, created_at: d },
  alerts: { alert_id: s, user_id: s, alert_type: s, message: s, severity: s, is_read: b, created_at: d },
};
// Firebase Authentication holds the password, so password_hash stays empty.
// photo_path is not in the ERD; added on the user's request for a profile photo.
// An image has no label until recognition has run; a meal entry may have no image.
const optional = { users: ['password_hash', 'photo_path'], food_images: ['predicted_label', 'confidence'], meal_entries: ['image_id'] };

export function check(entity, data) {
  const fields = entities[entity];
  for (const f of Object.keys(data)) if (!fields[f]) throw new Error(`${entity}: unknown field ${f}`);
  for (const [f, valid] of Object.entries(fields)) {
    if (data[f] === undefined && optional[entity]?.includes(f)) continue;
    if (!valid(data[f])) throw new Error(`${entity}: invalid ${f}`);
  }
  return data;
}

// The key file is named by GOOGLE_APPLICATION_CREDENTIALS. The local emulator needs none.
export function connect(projectId) {
  const credential = process.env.FIRESTORE_EMULATOR_HOST ? undefined : applicationDefault();
  const db = getFirestore(initializeApp({ projectId, ...(credential && { credential }) }));
  // REST instead of gRPC: gRPC stalls on networks with a broken IPv6 route.
  db.settings({ preferRest: true });
  return db;
}
