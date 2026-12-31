# NutriLens AI model: work done (18 to 19 December 2026)

Branch: `other60%`. Commits: `a3ecc45` (180 dishes), `a3359f1` (final 48 dishes).
Document reference: FR-05 and FR-06 (Table 3.3), CNN with transfer learning (Table 3.15),
"CNN model training and evaluation" (Table 4.2).

## Why
The panel did not accept the earlier dataset of about 250 photos and asked for about
1 lakh (100,000) photos.

## Datasets downloaded (kept on the laptop, not in git)
| Dataset | Photos | Dishes | Licence | Folder |
|---|---|---|---|---|
| Food121-224 (Hugging Face, ItsNotRohit/Food121-224) | 121,000 | 121 (Food-101 + 20 Indian/Pakistani) | MIT | `dataset/external/food121/` (3.1 GB) |
| Khana (khana.omkar.xyz, arXiv 2509.06006) | 131,819 (1 unreadable file left out) | 80 Indian | Research and education use only | `dataset/external/khana/` (6.4 GB archive) |
| Own photos | 209 | 6 | Our own, credits in `dataset/photo_credits.csv` | `dataset/processed/` |
| **Total** | **253,027** | **180** | | |

Neither dataset has nihari, karahi or aloo gosht; they were added on 31 December (see the end of "Results").

## Laptop
Intel i7-7500U, 8 GB RAM, no GPU. So the ImageNet base is frozen: each photo goes through
it once, its features are saved in `ai/features/`, and only the classifier head is trained.
Fine-tuning the base needs a GPU and was not done.

Speed: MobileNetV2 about 48 photos/s, EfficientNetB0 about 32 photos/s.

## Results
| Run | Model | Dishes | Photos | Test accuracy | Top-3 |
|---|---|---|---|---|---|
| Earlier model | MobileNetV2 | 6 | 209 | 73.8% (42 test photos) | - |
| Comparison | MobileNetV2 | 123 | 121,209 | 59.3% | 76.9% |
| Comparison | EfficientNetB0 | 123 | 121,209 | **68.1%** | **83.5%** |
| All dishes | EfficientNetB0 | 180 | 253,027 | 70.6% | 85.7% |
| 48 dishes (19 December) | EfficientNetB0 | 48 | 100,139 | 88.2% | 96.3% |
| **Final (in the app)** | **EfficientNetB0** | **50** | **100,901** | **87.6%** | **96.1%** |

**Nihari, karahi and aloo gosht (31 December 2026).** Script: `ai/extra_dishes.py`.
- Training photos: SmartFoodAnalyzer dataset, Kaggle `alishba7800/smf-dataset` (Nutrients 2026, 18, 3173).
  871 files, but most are turned or blurred copies: about 97 different nihari photos, 218 karahi and only
  12 aloo gosht. Copies are grouped and a group is never split between training and test. The dataset
  states no licence; the paper says it is public and used for academic research.
- Check photos: 38 openly licensed Wikimedia Commons photos (`dataset/commons_credits.csv`).

| 38 real photos the model had not seen | First answer right | In the top 3 |
|---|---|---|
| Model of 19 December | 1 | 3 |
| With the Kaggle photos only | 5 | 11 |
| **Final method** (nihari 10 of 21, karahi 3 of 13, aloo gosht 1 of 4) | **14 (37%)** | **23 (61%)** |

The last row trains on two thirds of these photos and tests on the other third, three times. The app's
model is trained on all 38, so they cannot be used to test it again. The test figures for nihari 81%,
karahi 91% (32 photos) and aloo gosht 100% (2 photos) come from the Kaggle set itself and are too
good: **quote the 37%.**
The price: biryani went from 90% to 86%, roti from 84% to 81%. The earlier model is kept on the laptop in
`ai/model/before_dec31/`.

**MobileNetV2 vs EfficientNetB0:** on the same data, EfficientNetB0 was 8.8 points more
accurate, while MobileNetV2 was about 1.5 times faster. EfficientNetB0 was chosen.

**Why 48 dishes:** the app is for Pakistani users. Dishes like sushi or tacos are not
needed, and with fewer dishes the model has fewer look-alikes to confuse. Accuracy went
from 70.6% to 88.2%, and the photo count stays above 1 lakh.

Run of 19 December: train 78,087, validation 9,551, test 12,501 (photos the model never saw).
Head: dropout, dense 1024 ReLU, dropout, softmax, label smoothing 0.1, class weights.
Validation accuracy 89.4%.

## Accuracy per dish, 48-dish model of 19 December (test photos)
For the 50-dish model in the app see `ai/model/metrics.json`.

- **90% and above:** falooda 99%, besan laddu 98%, rasgulla 97%, jalebi 97%, palak paneer 96%,
  gulab jamun 96%, grilled sandwich 95%, puri bhaji 95%, chole bhature 94%, chocolate cake 94%,
  kofta 93%, pizza 93%, dal khichdi 93%, pani puri 92%, chai 92%, kathi rolls 91%, biryani 90%
- **80 to 90%:** naan 90%, chaas 90%, bhindi masala 90%, seekh kebab 88%, paratha 88%,
  french fries 87%, chicken curry 86%, samosa 86%, chicken wings 85%, rajma chawal 85%,
  omelette 85%, club sandwich 85%, roti 84%, donuts 84%, hamburger 84%, fish curry 83%,
  gajar ka halwa 83%, anda curry 83%, ice cream 83%, fried rice 82%, pakoda 82%, kulfi 82%
- **70 to 80%:** papdi chaat 80%, chana masala 79%, kheer 79%, spring rolls 79%, aloo gobi 76%, daal 74%
- **Weak:** phirni 60%, aloo mutter 57%, nihari 0% (only 7 photos)

The 50 dishes are in `ai/classes_pk.txt`.

## Files
| File | What it is | In git |
|---|---|---|
| `ai/train_large.py` | Feature extraction and training (`features <model>`, `train <model> [classes_pk.txt]`) | Yes |
| `ai/extra_dishes.py` | Adds nihari, karahi and aloo gosht, builds the final model | Yes |
| `ai/classes_pk.txt` | The 50 dishes | Yes |
| `ai/model/metrics.json`, `ai/model/labels.txt` | Results and labels of the app's model | Yes |
| `ai/model/nutrilens.keras` (35 MB) | The app's model (made by `extra_dishes.py finish`) | **No: laptop only, keep a backup** |
| `ai/model/nutrilens-old-mobilenetv2-6class.keras` | The earlier 6-dish model | No |
| `ai/features/` | Saved features (MobileNetV2: Food121 complete, Khana partly) | No |
| `backend/src/meals.js` | Links model labels to food items | Yes |

## Backend change
Model labels newly linked to food items that were already in the database: kofta,
fish curry, chana masala, chicken curry (offered as karahi, korma or aloo gosht for
the user to choose) and rajma chawal (lobia and plain rice). No nutrition value was added.

## Work of 19 December 2026 (after the training)
Checked against the whole document (FR-01 to FR-15, UC-01 to UC-11, non-functional
requirements, Tables 3.16 and 3.17). The code for every FR already exists on `other60%`.

1. **AI service speed (non-functional: result "within a few seconds").** On this laptop,
   TensorFlow took about 8 s for one photo but 0.07 s for two. `ai/service.py` now sends
   the photo twice and uses the first answer: **about 0.09 s per photo**.
2. **End-to-end check** (photo, AI service, backend `recognize`, nutrition): biryani, roti,
   palak paneer and aloo paratha recognised with their calories; jalebi recognised but has no
   nutrition item yet (UC-07, 1a); a samosa photo read as papdi chaat at 18% was flagged
   "please check" and Samosa offered from the top 3 (UC-05, 5a). On 30 held-out Khana photos:
   28 right, the other 2 had the right dish in the top 3.
3. **Confidence threshold:** kept at 0.6. On the 12,501 test photos: 26.9% are flagged
   "please check"; the rest are right 96.8% of the time.
4. **Nutrition database: 25 to 50 items.** 25 new items from USDA FoodData Central, FNDDS
   2021-2023 (released 2024-10-31), each with its fdcId, nutrients per 100 g and an FNDDS
   portion. Loaded into Firestore (`loaded: 50`). The FNDDS file is in
   `dataset/external/fndds/` (not in git).
   - 36 of the 48 dishes now lead to a food item (`LABEL_FOODS` in `backend/src/meals.js`).
   - Nearest items, for the user to confirm: aloo gobi and aloo mutter (vegetable curry),
     dal khichdi (lentil curry with rice), rajma chawal (lobia and rice), chicken curry
     (USDA chicken curry first, then karahi, korma, aloo gosht).
   - No item yet (USDA and the Pakistani paper have none): seekh kebab, anda curry,
     chole bhature, pani puri, papdi chaat, kathi rolls, jalebi, gulab jamun,
     gajar ka halwa, rasgulla, kulfi, falooda.
5. **Screen sizes:** `mobile/test/screen_sizes_test.dart` draws Onboarding, Log in and Sign up
   with the real font on 320x568, 360x800 and 430x932 phones: **9 of 9 pass**. Screens after
   log in need a signed-in account and were not tested this way.
6. **Unit tests:** `backend/test/unit.test.js` (`npm test`), **7 of 7 pass**: nutrient scaling,
   daily target, entity checks, photo type, food item values, labels to food items.

## Nutrition database: 54 items (19 December 2026)
4 more items from the Indian Nutrient Databank (INDB; Vijayakumar et al., Current Developments
in Nutrition 2024; github.com/lindsayjaacks/Indian-Nutrient-Databank-INDB-), file in
`dataset/external/indb/`: seekh kebab (mutton), anda curry, kathi roll (paneer), gajar ka halwa,
each with INDB's own serving size. Chole bhature now leads to chana and puri.
**41 of the 48 dishes** now lead to a food item. Loaded into Firestore (`loaded: 54`).

Left out on purpose: INDB counts all frying oil or syrup, so its gulab jamun (one piece
157 g, 918 kcal), bhatura (1,155 kcal), rasgulla (one piece 342 g) and kulfi (270 g) are
not realistic. Still without an item: pani puri, papdi chaat, jalebi, gulab jamun,
rasgulla, kulfi, falooda (the app lets the user pick an item, UC-07 1a).

Code check: `flutter analyze` no issues; unused "coming soon" widgets removed. The "Add target?"
link on Home (not in the document) was removed on the user's decision; the app has no
"coming soon" left.

## Full check against the document (31 December 2026)
Every chapter, table and figure was compared with the code. Built or corrected:

| Document | What was missing | Now |
|---|---|---|
| FR-11, Figure 4.3 | Protein, carbs and fat had no daily target | Targets on Home and in the log: protein 15%, carbs 55%, fat 30% of the calorie target (see note) |
| High Fidelity Prototype (Chapter 4) | Bottom bar had no Log | Home, Log, Scan, Insights, Profile. Diet coach moved to the top of Home |
| FR-10, Figure 4.4 | No day arrows, no "Add food" | Both added; food can be logged without a photo |
| FR-06, UC-07 1a | A dish without values was shown under the name of the model's second guess | It keeps its own name and says the values are not available |
| FR-14, Figure 4.5 | Fat alert looked at one day only | Also says on how many of the last 7 days fat was too high |
| UC-08 step 4, Figure 4.8 | Saving a meal updated alerts only | Recommendations are updated too |
| FR-13, Figure 4.5 | No advice for the calories left today; sweets or drinks could be suggested as a meal | Suggests a dish with one roti that fits today's target; only real meals are suggested |
| Reliability | A retry after a slow connection could log the meal twice; a failed alert check looked like a failed save | Same entry is stored once; the save is confirmed first |
| Security | A meal could point to another user's photo | Refused |
| Legal and Ethical Feasibility | Medical note was indirect | "It is not a substitute for professional medical advice" |
| Portability (iOS) | Login was not kept on an iPhone | Code added in `AppDelegate.swift`; not compiled, that needs a Mac |

Note: Figure 4.3 shows 75 g protein, 250 g carbs and 65 g fat at 2,000 kcal but gives no rule.
The shares used follow the WHO/FAO population goals and give 75, 275 and 67 g.

**Nutrition database: 60 items, 49 of 50 dishes.** Jalebi is from the Food Composition Table for
Pakistan (row 190, document reference [23]); gulab jamun from the UK CoFID 2021 dataset (retail),
read on patient.info. Neither gives a serving weight, so the portion shown is 100 g. Added later
the same day, also with a 100 g portion: pani puri, falooda and kulfi from the nutrition table of the peer-reviewed
paper Nutrients 2026, 18, 3173 (supplement), and rasgulla from the Haldiram's product label. Still without
trustworthy values: papdi chaat (only packet snacks were found).

**Checks run:** backend 11 of 11 and app 30 of 30 tests pass; `flutter analyze` has no issues. The full flow
(photo, AI model, item, log, retry, alerts, coach) was run on a local Firestore emulator.
Not tested on a phone.

## Still to do
1. Test the whole app on a phone (FR-01 to FR-15), then integration and user testing (Table 3.16).
2. Deployment (Render): HTTPS, and login, profile and photos through the backend. Today the app
   talks to Firebase directly for these; the document wants everything through the backend.
3. iPhone: a Mac to build it and an iOS app in Firebase (`GoogleService-Info.plist`).
4. Final report chapters: implementation, testing, conclusion.
5. A value for papdi chaat, and own photos of nihari, karahi and aloo gosht (300 to 500 each).
6. Better accuracy (90%+) needs fine-tuning on a GPU, for example Google Colab. Colab is not in the
   document, so ask the user first.
