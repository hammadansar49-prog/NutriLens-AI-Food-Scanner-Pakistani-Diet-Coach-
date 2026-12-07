import { randomUUID } from 'node:crypto';
import { check } from './db.js';
import { ApiError } from './errors.js';

// Choices shown in the Health Profile screen (Figure 4.2) and Section 1.8.
const GENDERS = ['Male', 'Female'];
const CONDITIONS = ['Diabetes', 'Hypertension', 'Obesity'];
const PREFERENCES = ['Vegetarian', 'Non-vegetarian'];
const GOALS = ['Weight loss', 'Muscle gain'];
// UC-03 requires range checks but gives no limits; these are placeholders.
const RANGES = { age: [10, 100], height_cm: [100, 250], weight_kg: [25, 300] };

// The document (Section 2.2) gives Mifflin-St Jeor but no activity level or goal
// adjustment; the user asked for the goal to count. The profile has no activity
// question, so the lowest level (sedentary, x1.2) is used.
const SEDENTARY = 1.2;
// Weight loss: 500 kcal below, the lower end of the NHS/NICE 500-600 kcal deficit.
// Muscle gain: 250 kcal above, within 200-300 kcal (PMC6680710).
const GOAL_CHANGE = { 'Weight loss': -500, 'Muscle gain': 250 };

// Health conditions (Section 1: diabetes, hypertension, obesity; user's request,
// 2026-12-07) can lower the target further; the largest cut wins:
// diabetes with BMI 25+: -500 (ADA Standards of Care, 500-750 kcal/day);
// hypertension with BMI 25+: -500 (2017 ACC/AHA weight loss advice, NHLBI 500 kcal);
// obesity ticked or BMI 30+: -600 (NICE CG189). Same rule as mobile/lib/api.dart.
export function dailyCalorieTarget({ age, gender, height_cm, weight_kg, goal, health_conditions = [] }) {
  const resting = 10 * weight_kg + 6.25 * height_cm - 5 * age + (gender === 'Male' ? 5 : -161);
  const bmi = weight_kg / (height_cm / 100) ** 2;
  const cuts = [GOAL_CHANGE[goal] ?? 0];
  if (bmi >= 25 && health_conditions.includes('Diabetes')) cuts.push(-500);
  if (bmi >= 25 && health_conditions.includes('Hypertension')) cuts.push(-500);
  if (bmi >= 30 || health_conditions.includes('Obesity')) cuts.push(-600);
  // A loss target never goes below resting energy.
  return Math.round(Math.max(resting, resting * SEDENTARY + Math.min(...cuts)));
}

function validate(input) {
  const fields = {};
  for (const [f, [min, max]] of Object.entries(RANGES)) {
    if (typeof input[f] !== 'number' || !(input[f] >= min && input[f] <= max)) fields[f] = `Enter a value from ${min} to ${max}.`;
  }
  if (!fields.age && !Number.isInteger(input.age)) fields.age = 'Enter a whole number.';
  if (!GENDERS.includes(input.gender)) fields.gender = 'Select a gender.';
  const c = input.health_conditions;
  if (!Array.isArray(c) || c.some((x) => !CONDITIONS.includes(x)) || new Set(c).size !== c.length) fields.health_conditions = 'Select valid health conditions.';
  if (!PREFERENCES.includes(input.dietary_preferences)) fields.dietary_preferences = 'Select a dietary preference.';
  if (!GOALS.includes(input.goal)) fields.goal = 'Select a goal.';
  if (Object.keys(fields).length) throw new ApiError(400, 'Please correct the highlighted fields.', fields);
  const { age, gender, height_cm, weight_kg, health_conditions, dietary_preferences, goal } = input;
  return { age, gender, height_cm, weight_kg, health_conditions, dietary_preferences, goal };
}

export function profileService(db) {
  const profiles = db.collection('health_profiles');
  const view = (p) => ({ ...p, daily_calorie_target: dailyCalorieTarget(p) });
  return {
    async get(userId) {
      const p = (await profiles.doc(userId).get()).data();
      if (!p) throw new ApiError(404, 'Health profile not set up yet.');
      return view(p);
    },

    // UC-03
    async save(userId, input) {
      const data = validate(input);
      const ref = profiles.doc(userId);
      const p = await db.runTransaction(async (t) => {
        const old = (await t.get(ref)).data();
        const next = check('health_profiles', { profile_id: old?.profile_id ?? randomUUID(), user_id: userId, ...data });
        t.set(ref, next);
        return next;
      });
      return view(p);
    },
  };
}
