import { ApiError } from './errors.js';
import { check } from './db.js';
import { dailyCalorieTarget } from './profile.js';

// FR-05 to FR-15: recognition, portions, nutrition, the daily log, history,
// recommendations and alerts. Every value comes from the localized nutrition
// database (food_items) or from the user's own logged meals.

const MEAL_TYPES = ['Breakfast', 'Lunch', 'Dinner', 'Snack'];
const DATE = /^\d{4}-\d{2}-\d{2}$/;
// The CNN's labels (dataset/labels.txt) and the food items they stand for.
// The first item is the default; the others are offered as corrections (UC-05, 5a).
export const LABEL_FOODS = {
  biryani: ['pk-chicken-biryani', 'fdc-2706490', 'fdc-2708985'],
  daal: ['pk-daal'],
  roti: ['pk-fct-19'],
  naan: ['fdc-2707613'],
  paratha: ['pk-fct-20'],
  nihari: ['pk-nihari'],
  kofta: ['pk-kofta'],
  fish_curry: ['pk-fish-curry'],
  chana_masala: ['pk-chana'],
  chicken_curry: ['fdc-2706437', 'pk-chicken-karahi', 'pk-beef-korma', 'pk-aloo-gosht'],
  palak_paneer: ['fdc-2709631'],
  puri_bhaji: ['fdc-2707714'],
  fried_rice: ['fdc-2708952'],
  samosa: ['fdc-2708730'],
  pakoda: ['fdc-2710066'],
  chicken_wings: ['fdc-2706056'],
  french_fries: ['fdc-2709456'],
  kheer: ['fdc-2705685'],
  phirni: ['fdc-2705686'],
  besan_laddu: ['fdc-2710351'],
  chai: ['fdc-2710506'],
  chaas: ['fdc-2705393'],
  omelette: ['fdc-2707198'],
  pizza: ['fdc-2708614'],
  hamburger: ['fdc-2706920'],
  club_sandwich: ['fdc-2706993'],
  grilled_sandwich: ['fdc-2705801'],
  spring_rolls: ['fdc-2708700'],
  ice_cream: ['fdc-2705629'],
  donuts: ['fdc-2708062'],
  chocolate_cake: ['fdc-2707866'],
  bhindi_masala: ['fdc-2709947'],
  seekh_kebab: ['indb-bfp199'],
  anda_curry: ['indb-bfp240'],
  kathi_rolls: ['indb-asc149'],
  gajar_ka_halwa: ['indb-asc295'],
  // Nearest dishes in the database; the user confirms or corrects (FR-07).
  aloo_gobi: ['fdc-2710067'],
  aloo_mutter: ['fdc-2710067'],
  dal_khichdi: ['fdc-2707432', 'pk-daal'],
  rajma_chawal: ['pk-lobia', 'pk-plain-rice'],
  chole_bhature: ['pk-chana', 'fdc-2707714'],
  // No item in the database yet (UC-07, 1a): pani puri, papdi chaat, jalebi, gulab jamun,
  // rasgulla, kulfi, falooda. USDA and the Pakistani paper have none, and INDB's values
  // for gulab jamun, rasgulla and kulfi count all frying oil or syrup (e.g. one gulab
  // jamun 918 kcal), so they are left out. The user picks an item from the list.
};
// Below this confidence the result screen asks the user to check the item
// (UC-05, 5a: "the confidence is low"). The document gives no number.
const LOW_CONFIDENCE = 0.6;
// Items without meat, for vegetarian users' suggestions.
const VEGETARIAN = new Set(['fdc-2708985', 'pk-fct-19', 'fdc-2707613', 'pk-fct-20', 'pk-daal', 'pk-chana', 'pk-chana-daal', 'pk-mash-daal', 'pk-lobia', 'pk-plain-rice', 'pk-vegetable-rice', 'pk-baingan',
  'fdc-2709631', 'fdc-2707714', 'fdc-2708952', 'fdc-2708730', 'fdc-2710066', 'fdc-2709456', 'fdc-2705685', 'fdc-2705686', 'fdc-2710351',
  'fdc-2710506', 'fdc-2705393', 'fdc-2705801', 'fdc-2708700', 'fdc-2705629', 'fdc-2708062', 'fdc-2707866', 'fdc-2710067', 'fdc-2709947', 'fdc-2707432', 'indb-asc149', 'indb-asc295']);
// WHO healthy diet fact sheet (document reference [1]): total fat under 30% of
// energy intake, salt under 5 g a day, at least 400 g of fruit and vegetables.
const WHO_FAT_SHARE = 0.3;

const round1 = (v) => Math.round(v * 10) / 10;

/** FR-09: nutrients of an item for a portion, from its values per 100 g. */
export function nutrients(item, grams) {
  const f = grams / 100;
  return {
    calories: Math.round(item.calories_per_100g * f),
    protein_g: round1(item.protein_per_100g * f),
    carbs_g: round1(item.carbs_per_100g * f),
    fat_g: round1(item.fat_per_100g * f),
  };
}

const sum = (rows) => rows.reduce((t, r) => ({
  calories: t.calories + r.calories, protein_g: round1(t.protein_g + r.protein_g),
  carbs_g: round1(t.carbs_g + r.carbs_g), fat_g: round1(t.fat_g + r.fat_g),
}), { calories: 0, protein_g: 0, carbs_g: 0, fat_g: 0 });

function shiftDate(date, days) {
  const d = new Date(`${date}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString().slice(0, 10);
}

export function mealService(db, aiUrl) {
  const foods = db.collection('food_items');
  const images = db.collection('food_images');
  const logs = db.collection('meal_logs');
  const entries = db.collection('meal_entries');
  const recs = db.collection('recommendations');
  const alerts = db.collection('alerts');
  const profiles = db.collection('health_profiles');

  let cache;
  async function allFoods() {
    if (!cache) cache = (await foods.get()).docs.map((d) => d.data()).sort((a, b) => a.name.localeCompare(b.name));
    return cache;
  }
  async function food(id) {
    const item = (await allFoods()).find((f) => f.food_id === id);
    if (!item) throw new ApiError(400, 'Select a food item from the list.');
    return item;
  }
  async function target(uid) {
    const p = (await profiles.doc(uid).get()).data();
    return p ? dailyCalorieTarget(p) : null;
  }
  async function dayEntries(uid, date) {
    const snap = await entries.where('log_id', '==', `${uid}_${date}`).get();
    return snap.docs.map((d) => d.data());
  }

  /** FR-14, UC-11: checks the day's log and stores an alert per broken limit, once a day. */
  async function evaluate(uid, date) {
    const [rows, goal, profile] = await Promise.all([dayEntries(uid, date), target(uid), profiles.doc(uid).get()]);
    const t = sum(rows);
    const conditions = profile.data()?.health_conditions ?? [];
    // Users with diabetes or hypertension get these alerts as high severity.
    const severity = conditions.length ? 'High' : 'Medium';
    const found = [];
    if (goal && t.calories > goal) {
      found.push({ alert_type: 'Calorie target exceeded', message: `You have eaten ${t.calories} kcal today, ${t.calories - goal} kcal over your daily target of ${goal} kcal.` });
    }
    const fatShare = t.calories ? (t.fat_g * 9) / t.calories : 0;
    if (t.calories >= 300 && fatShare > WHO_FAT_SHARE) {
      found.push({ alert_type: 'High fat intake', message: `Fat is ${Math.round(fatShare * 100)}% of today's calories. WHO advises keeping it under 30%.` });
    }
    const created = [];
    for (const a of found) {
      const alert_id = `${uid}_${date}_${a.alert_type.replace(/\W+/g, '-').toLowerCase()}`;
      const ref = alerts.doc(alert_id);
      const data = check('alerts', { alert_id, user_id: uid, ...a, severity, is_read: false, created_at: new Date() });
      try {
        await ref.create(data);
        created.push(data);
      } catch (e) {
        if (e.code !== 6) throw e; // ALREADY_EXISTS: this alert was raised today.
        await ref.update({ message: a.message });
      }
    }
    return created;
  }

  return {
    /** UC-05, 5a: the searchable list of food items. */
    async foods() {
      return allFoods();
    },

    /** UC-05: forwards the photo to the recognition service and returns the item to confirm. */
    async recognize(uid, imageId, data) {
      let result;
      try {
        const res = await fetch(`${aiUrl}/recognize`, { method: 'POST', body: data, signal: AbortSignal.timeout(20000) });
        result = await res.json();
        if (!res.ok) throw new ApiError(400, result.error || 'The photo could not be read.');
      } catch (e) {
        if (e instanceof ApiError) throw e;
        throw new ApiError(503, 'Food recognition is not running right now. Please try again later.');
      }
      if (imageId) {
        const ref = images.doc(String(imageId));
        const img = (await ref.get()).data();
        if (img?.user_id === uid) await ref.update({ predicted_label: result.label, confidence: result.confidence });
      }
      const all = await allFoods();
      const ids = [...new Set(result.top.flatMap((t) => LABEL_FOODS[t.label] ?? []))];
      const view = (f) => ({ ...f, portion: nutrients(f, f.standard_portion_g) });
      const suggestions = ids.map((id) => all.find((f) => f.food_id === id)).filter(Boolean).map(view);
      return { label: result.label, confidence: result.confidence, low_confidence: result.confidence < LOW_CONFIDENCE, top: result.top, food: suggestions[0] ?? null, suggestions };
    },

    /** UC-07: values for a chosen item and portion. */
    async nutrition(foodId, grams) {
      const item = await food(foodId);
      return { ...item, portion_grams: grams, ...nutrients(item, grams) };
    },

    /** UC-08: stores the entry, updates the day's total and checks alerts. */
    async log(uid, input) {
      const date = String(input.date ?? '');
      const grams = Number(input.portion_grams);
      const fields = {};
      if (!DATE.test(date)) fields.date = 'Select a date.';
      if (!MEAL_TYPES.includes(input.meal_type)) fields.meal_type = 'Select a meal type.';
      if (!(grams >= 10 && grams <= 2000)) fields.portion_grams = 'Enter a portion from 10 to 2000 g.';
      if (Object.keys(fields).length) throw new ApiError(400, 'Please correct the highlighted fields.', fields);
      const item = await food(String(input.food_id));
      const log_id = `${uid}_${date}`;
      const entry_id = entries.doc().id;
      const entry = check('meal_entries', {
        entry_id, log_id, food_id: item.food_id, meal_type: input.meal_type, portion_grams: grams, ...nutrients(item, grams),
        ...(input.image_id ? { image_id: String(input.image_id) } : {}),
      });
      await db.runTransaction(async (tx) => {
        const logRef = logs.doc(log_id);
        const log = (await tx.get(logRef)).data();
        tx.set(logRef, check('meal_logs', { log_id, user_id: uid, log_date: date, total_calories: (log?.total_calories ?? 0) + entry.calories }));
        tx.create(entries.doc(entry_id), entry);
      });
      const newAlerts = await evaluate(uid, date);
      return { entry: { ...entry, name: item.name }, alerts: newAlerts };
    },

    /** FR-11: the day's entries and totals against the target. */
    async day(uid, date) {
      if (!DATE.test(date)) throw new ApiError(400, 'Select a date.');
      const [rows, goal, all] = await Promise.all([dayEntries(uid, date), target(uid), allFoods()]);
      const named = rows.map((r) => ({ ...r, name: all.find((f) => f.food_id === r.food_id)?.name ?? r.food_id }));
      return { date, target: goal, totals: sum(rows), entries: named };
    },

    /** FR-12, UC-09: daily totals for the last 7 or 30 days. */
    async history(uid, period, end) {
      if (!DATE.test(end)) throw new ApiError(400, 'Select a date.');
      const days = period === 'month' ? 30 : 7;
      const start = shiftDate(end, -(days - 1));
      const snap = await logs.where('user_id', '==', uid).get();
      const ids = snap.docs.map((d) => d.data()).filter((l) => l.log_date >= start && l.log_date <= end).map((l) => l.log_id);
      const rows = [];
      for (let i = 0; i < ids.length; i += 30) {
        rows.push(...(await entries.where('log_id', 'in', ids.slice(i, i + 30)).get()).docs.map((d) => d.data()));
      }
      const list = [];
      for (let i = 0; i < days; i++) {
        const date = shiftDate(start, i);
        list.push({ date, ...sum(rows.filter((r) => r.log_id === `${uid}_${date}`)) });
      }
      return { period: days === 30 ? 'month' : 'week', target: await target(uid), days: list, totals: sum(rows) };
    },

    /** FR-13, UC-10: suggestions from the profile, goal and the last 7 days. */
    async recommendations(uid, today) {
      if (!DATE.test(today)) throw new ApiError(400, 'Select a date.');
      const [p, h, all] = await Promise.all([profiles.doc(uid).get().then((d) => d.data()), this.history(uid, 'week', today), allFoods()]);
      const logged = h.days.filter((d) => d.calories > 0);
      const out = [];
      const add = (category, message) => out.push({ category, message });
      const pool = all.filter((f) => p?.dietary_preferences !== 'Vegetarian' || VEGETARIAN.has(f.food_id));
      const per = (f) => nutrients(f, f.standard_portion_g);
      const best = (key, dir) => [...pool].sort((a, b) => dir * (per(a)[key] - per(b)[key]))[0];
      const fmt = (f) => `${f.name} (${f.standard_portion_g} g: ${per(f).calories} kcal)`;

      if (!p || logged.length === 0) {
        add('General', 'Eat a variety of foods each day, including at least 400 g of fruit and vegetables (WHO).');
        add('General', 'Keep fat under 30% of your daily calories and salt under 5 g a day (WHO).');
        add('General', p ? 'Scan and log your meals for a few days to get suggestions made for you.' : 'Complete your health profile to get suggestions made for you.');
      } else {
        const goal = h.target;
        const avg = Math.round(logged.reduce((t, d) => t + d.calories, 0) / logged.length);
        const fat = logged.reduce((t, d) => t + d.fat_g, 0) * 9;
        const kcal = logged.reduce((t, d) => t + d.calories, 0);
        if (avg > goal) {
          add('Calories', `Your average on logged days is ${avg} kcal, above your target of ${goal} kcal. Try smaller portions or lighter choices such as ${fmt(best('calories', 1))}.`);
        } else if (p.goal === 'Muscle gain' && avg < goal * 0.9) {
          add('Calories', `Your average on logged days is ${avg} kcal, below your target of ${goal} kcal for muscle gain. Add a meal or a larger portion.`);
        } else {
          add('Calories', `Your average on logged days is ${avg} kcal against a target of ${goal} kcal. Keep it up.`);
        }
        if (kcal && fat / kcal > WHO_FAT_SHARE) {
          add('Fat', `Fat made up ${Math.round((fat / kcal) * 100)}% of your calories this week (WHO advises under 30%). A lower-fat choice is ${fmt(best('fat_g', 1))}.`);
        }
        if (p.goal === 'Muscle gain') add('Protein', `For muscle gain, include protein-rich food. From your list, ${fmt(best('protein_g', -1))} gives ${per(best('protein_g', -1)).protein_g} g of protein.`);
        if (p.goal === 'Weight loss') add('Weight loss', `Bread choices differ a lot: a standard ${fmt(all.find((f) => f.food_id === 'pk-fct-19'))} against ${fmt(all.find((f) => f.food_id === 'pk-fct-20'))}.`);
        if (p.health_conditions.includes('Diabetes')) add('Diabetes', `Watch carbohydrate portions. ${fmt(best('carbs_g', 1))} has the fewest carbohydrates per serving in your list (${per(best('carbs_g', 1)).carbs_g} g).`);
        if (p.health_conditions.includes('Hypertension')) add('Hypertension', 'Keep salt under 5 g a day (WHO): go easy on salty curries and add less salt while cooking.');
      }
      const old = await recs.where('user_id', '==', uid).get();
      const batch = db.batch();
      old.docs.forEach((d) => batch.delete(d.ref));
      const now = new Date();
      const saved = out.map((r, i) => check('recommendations', { rec_id: `${uid}_${i}`, user_id: uid, message: r.message, category: r.category, created_at: now }));
      saved.forEach((r) => batch.set(recs.doc(r.rec_id), r));
      await batch.commit();
      return { recommendations: saved, general: !p || logged.length === 0 };
    },

    /** UC-11: the user's alerts, newest first. */
    async alerts(uid) {
      const snap = await alerts.where('user_id', '==', uid).get();
      return snap.docs.map((d) => ({ ...d.data(), created_at: d.data().created_at.toDate() })).sort((a, b) => b.created_at - a.created_at).slice(0, 50);
    },

    async readAlert(uid, id) {
      const ref = alerts.doc(String(id ?? ''));
      const a = (await ref.get()).data();
      if (!a || a.user_id !== uid) throw new ApiError(404, 'Alert not found.');
      await ref.update({ is_read: true });
    },
  };
}
