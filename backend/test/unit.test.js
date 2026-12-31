// Unit tests (Table 3.16: "Unit, integration and user testing").
// Run: npm test   (Node's built-in test runner, no extra package)
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { check } from '../src/db.js';
import { imageType } from '../src/images.js';
import { highFat, LABEL_FOODS, macroTargets, matchFoods, mealThatFits, nutrients } from '../src/meals.js';
import { dailyCalorieTarget } from '../src/profile.js';

const foods = JSON.parse(readFileSync(new URL('../data/food_items.json', import.meta.url), 'utf8'));
const labels = readFileSync(new URL('../../ai/model/labels.txt', import.meta.url), 'utf8').split(/\s+/).filter(Boolean);

test('TC-U01 FR-09: nutrients are scaled from per-100 g values to the portion', () => {
  const item = { calories_per_100g: 200, protein_per_100g: 10, carbs_per_100g: 25.5, fat_per_100g: 8 };
  assert.deepEqual(nutrients(item, 150), { calories: 300, protein_g: 15, carbs_g: 38.3, fat_g: 12 });
  assert.deepEqual(nutrients(item, 0), { calories: 0, protein_g: 0, carbs_g: 0, fat_g: 0 });
});

test('TC-U02 FR-11: daily target uses Mifflin-St Jeor, sedentary, and the goal', () => {
  // Male, 30, 175 cm, 70 kg: resting 1648.75 kcal, x1.2 = 1978.5.
  // Weight loss: 1978.5 - 500 = 1478.5 is below resting, so resting (1649) is kept.
  // Muscle gain: 1978.5 + 250 = 2228.5, so 2229.
  assert.equal(dailyCalorieTarget({ age: 30, gender: 'Male', height_cm: 175, weight_kg: 70, goal: 'Weight loss' }), 1649);
  assert.equal(dailyCalorieTarget({ age: 30, gender: 'Male', height_cm: 175, weight_kg: 70, goal: 'Muscle gain' }), 2229);
});

test('TC-U03 FR-11: a loss target never goes below resting energy', () => {
  const p = { age: 40, gender: 'Female', height_cm: 160, weight_kg: 90, goal: 'Weight loss', health_conditions: ['Obesity'] };
  const resting = 10 * 90 + 6.25 * 160 - 5 * 40 - 161;
  assert.equal(dailyCalorieTarget(p), resting);
});

test('TC-U04 Table 3.17: data is checked against the entity fields', () => {
  assert.throws(() => check('alerts', { alert_id: 'a', extra: 1 }), /unknown field extra/);
  assert.throws(() => check('food_items', { food_id: 'x', name: 'X', category: 'C', standard_portion_g: '100', calories_per_100g: 1, protein_per_100g: 1, carbs_per_100g: 1, fat_per_100g: 1 }), /invalid standard_portion_g/);
});

test('TC-U05 FR-04: only JPEG and PNG photos are accepted', () => {
  assert.equal(imageType(Buffer.from([0xff, 0xd8, 0xff, 0xe0])), 'jpg');
  assert.equal(imageType(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0])), 'png');
  assert.equal(imageType(Buffer.from('GIF89a....')), null);
});

test('TC-U06 Consistency: every food item has valid values in grams and kilocalories', () => {
  for (const f of foods) {
    const { source, ...item } = f;
    assert.doesNotThrow(() => check('food_items', item), f.name);
    assert.ok(source, `${f.name} has a source`);
    assert.ok(item.protein_per_100g + item.carbs_per_100g + item.fat_per_100g <= 100, `${f.name} macros fit in 100 g`);
  }
});

test('TC-U07 FR-05/FR-09: model labels point only to food items that exist', () => {
  const ids = new Set(foods.map((f) => f.food_id));
  for (const [label, list] of Object.entries(LABEL_FOODS)) {
    assert.ok(labels.includes(label), `${label} is a model label`);
    for (const id of list) assert.ok(ids.has(id), `${label} -> ${id} exists`);
  }
});

test('TC-U08 FR-11: macronutrient targets add up to the calorie target', () => {
  assert.deepEqual(macroTargets(2000), { protein_g: 75, carbs_g: 275, fat_g: 67 });
  assert.equal(macroTargets(null), null);
});

test('TC-U09 FR-14: high fat means more than 30% of a real day of eating', () => {
  assert.equal(highFat({ calories: 1000, fat_g: 40 }), true);
  assert.equal(highFat({ calories: 1000, fat_g: 33 }), false);
  assert.equal(highFat({ calories: 100, fat_g: 10 }), false);
});

test('TC-U10 FR-06: a dish without an item is never shown as the second guess', () => {
  const top = [{ label: 'papdi_chaat', confidence: 0.9 }, { label: 'samosa', confidence: 0.05 }];
  const r = matchFoods(top, foods);
  assert.equal(r.food, null);
  assert.deepEqual(r.suggestions.map((f) => f.name), ['Samosa']);
  assert.equal(matchFoods([{ label: 'jalebi' }], foods).food.name, 'Jalebi');
});

test('TC-U11 FR-13: the suggested meal with one roti fits in the calories left', () => {
  for (const left of [300, 500, 900]) {
    const f = mealThatFits(foods, left);
    assert.ok(nutrients(f, f.standard_portion_g).calories + 104 <= left, `${f.name} fits ${left}`);
  }
  assert.equal(mealThatFits(foods, 50), null);
});
