<p align="center">
  <img src="docs/logo-banner.png" alt="NutriLens: Snap your food. Know your nutrition." width="720">
</p>

# NutriLens: AI food scanner and diet coach for Pakistani cuisine

NutriLens is a mobile app that recognises Pakistani dishes from a photo, works out their calories and nutrients, and gives the user personal diet advice and health alerts. Popular apps such as MyFitnessPal and Google Fit are built around Western food and miss home-cooked meals like biryani, nihari and daal. NutriLens is built for them.

This is a Final Year Project. The `main` branch holds the **40%** stage. This branch (`other60%`) carries the work after it: food recognition with a trained CNN, nutrition analysis, the daily log, insights, the diet coach and health alerts.

- 📄 [Progress report (PDF)](docs/NutriLens-Progress-Report.pdf)
- 📊 [Presentation (PowerPoint)](docs/NutriLens-Presentation.pptx)

---

## How it works

| 1. Snap | 2. Recognise | 3. Measure | 4. Guide |
|---|---|---|---|
| Take or upload a photo of the meal | A CNN model identifies the Pakistani dish | Portion size, calories, protein, carbs and fat | Insights, diet tips and health alerts |
| ✅ Working | ✅ Working (87.6% accuracy, 50 dishes) | ✅ Working (60 food items) | ✅ Working |

## Progress

| Work item | Status |
|---|---|
| Requirements, literature review, system design, interface prototype | ✅ Done |
| Development environment (Flutter, Node.js, Python, Firebase) | ✅ Done |
| Mobile app: authentication, health profile, camera | ✅ Working |
| Backend API and database schema | ✅ Working |
| Food image dataset (about 1 lakh photos, 50 dishes) | ✅ Done |
| CNN training and evaluation (EfficientNetB0, 87.6% test accuracy) | ✅ Done |
| Localized nutrition database (60 food items, 49 of 50 dishes covered) | 🟡 Papdi chaat still without values |
| Portion and nutrition analysis, daily log, insights | ✅ Working |
| Recommendations and health alerts | ✅ Working |
| Automated tests (backend 11, app 30) | ✅ Passing |
| Phone testing, user testing and deployment | 🔜 Final phase |

## AI model

| | |
|---|---|
| Model | EfficientNetB0, transfer learning (ImageNet base frozen, trained classifier head) |
| Photos | 100,901 (train 78,752, validation 9,599, test 12,550) |
| Dishes | 50 eaten in Pakistan ([list](ai/classes_pk.txt)) |
| **Test accuracy** | **87.6%** (top-3: 96.1%) |
| Speed | about 0.09 s per photo on a laptop CPU |

Photos come from [Food121-224](https://huggingface.co/datasets/ItsNotRohit/Food121-224) (MIT), [Khana](https://khana.omkar.xyz) (research and education use), [SmartFoodAnalyzer](https://www.kaggle.com/datasets/alishba7800/smf-dataset) (academic use), Wikimedia Commons ([credits](dataset/commons_credits.csv)) and our own photos. MobileNetV2 was also trained on the same data: EfficientNetB0 was 8.8 points more accurate, so it was chosen.

Some results: naan 88%, paratha 88%, seekh kebab 88%, biryani 86%, samosa 84%, roti 81%, chicken curry 80%, daal 78%.

Nihari, karahi and aloo gosht are new and still weak on photos from other sources: the first answer was right for 14 of 38 unseen Wikimedia photos, and the dish was in the top 3 for 23 of 38. More real photos of them are needed.

The full story (datasets, comparison, per-dish accuracy, what is left) is in [docs/ai-model-progress.md](docs/ai-model-progress.md). The photos and the trained model (`ai/model/nutrilens.keras`) are too large for GitHub and are kept outside the repository.

---

## Look and feel

The design is light and friendly so food tracking feels easy, not clinical.

- **Colours:** a warm off-white background (`#F6F5F3`) with a soft green glow at the top. The main colour is a fresh green gradient (`#6EDB9A` to `#1FA463`), used for buttons, highlights and progress. Text is near-black (`#111114`), with grey (`#6E6E76`) for hints.
- **Font:** Plus Jakarta Sans, bold and rounded for headings, clean for body text.
- **Shapes:** large rounded white cards with soft shadows, pill-shaped buttons, and round icon buttons.
- **Motion:** each screen's cards slide up gently when it opens.
- **Compact layout:** everything is drawn slightly smaller so more fits on one screen.
- **Portrait only:** the app always stays upright.
- **App icon:** a black rounded square with green scan corners around a food bowl.
- **Messages:** short notices appear as light, clear cards at the bottom, never as dark bars.
- **First-run guide:** on first open, the screen dims and a card points to the Scan button, the date strip, Insights and Profile one by one, with **Skip** and **Next**.

## Screens: account, profile, scanner and insights

<table>
<tr>
<td align="center" width="25%"><img src="docs/screens/login.png" width="190"><br><b>Log in</b></td>
<td align="center" width="25%"><img src="docs/screens/signup.png" width="190"><br><b>Sign up</b></td>
<td align="center" width="25%"><img src="docs/screens/home.png" width="190"><br><b>Home</b></td>
<td align="center" width="25%"><img src="docs/screens/profile.png" width="190"><br><b>Health profile</b></td>
</tr>
<tr>
<td align="center"><img src="docs/screens/account.png" width="190"><br><b>My account</b></td>
<td align="center"><img src="docs/screens/changepassword.png" width="190"><br><b>Change password</b></td>
<td align="center"><img src="docs/screens/scan.png" width="190"><br><b>Scanner</b></td>
<td align="center"><img src="docs/screens/insights.png" width="190"><br><b>Insights</b></td>
</tr>
</table>

- **Log in:** a colourful food bowl at the top and a white sheet below with email and password. It has a show/hide eye, "Forgot password?", a green **Log In** button and **Continue with Google**. (FR-02)
- **Sign up:** name, email and password, with a green **Sign Up** button at the bottom. (FR-01)
- **Home:**
  - "Hi, name" greeting with the bell for health alerts.
  - A week strip of dates. Future dates are dimmed and cannot be opened.
  - A ring showing calories left against the daily target, with protein, carbs and fat bars against their own targets.
  - Today's meals.
  - A floating bottom bar: Home, Log, the green **Scan** button, Insights and Profile. The Diet coach opens from the top, next to the bell.
- **Health profile:** age, height (cm or ft) and weight on scroll-wheel pickers, plus gender, health conditions (diabetes, hypertension), vegetarian or not, and goal (weight loss or muscle gain). The daily calorie target is worked out from these. (FR-03)
- **My account:** profile photo, name and email, with links to change password and the health profile.
- **Change password:** current and new password. Forgot password sends a reset email.
- **Scanner:** a dark full-screen camera with white scan corners and a moving green scan line. It shows hints such as "Point the camera at your food", auto-captures when the plate is steady, and has a gallery button. (FR-04)
- **Insights:**
  - Tiles for daily target, BMI and weight.
  - Rounded candle bars of meals scanned in the last 7 days.
  - Calorie and macro charts for the last week or month, from logged meals only. No made-up numbers are shown.

## Screens: recognition, log, coach and alerts

<table>
<tr>
<td align="center" width="25%"><img src="docs/screens/result.png" width="190"><br><b>Food result</b></td>
<td align="center" width="25%"><img src="docs/screens/dailylog.png" width="190"><br><b>Daily log</b></td>
<td align="center" width="25%"><img src="docs/screens/coach.png" width="190"><br><b>Diet coach</b></td>
<td align="center" width="25%"><img src="docs/screens/alerts.png" width="190"><br><b>Health alerts</b></td>
</tr>
</table>

- **Food result** (FR-05 to FR-09): the food photo, the recognised dish with a confidence bar, "Change food" (a searchable list when the model is unsure), Small / Medium / Large portion with a gram adjuster, and a calories, protein, carbs and fat card.
- **Daily log** (FR-10, FR-11): calories, protein, carbs and fat against their targets, then Breakfast, Lunch, Dinner and Snack sections. Arrows move between days, and **Add food** logs an item from the list without a photo.
- **Diet coach** (FR-13): a green "Today's focus" card and personal suggestions based on the profile and meals.
- **Health alerts** (FR-14, FR-15): calorie target crossed and high fat intake, in the app and as phone notifications.

Below 60% confidence the result screen asks the user to check the dish. On the test photos, 27% are flagged this way and the rest are right 96.8% of the time.

---

## Technology

| Part | Technology |
|---|---|
| Mobile app | Flutter (Dart), Android and iOS |
| Backend | Node.js, REST API, JSON over HTTPS |
| AI service | Python, TensorFlow, CNN with transfer learning (EfficientNetB0) |
| Database | Firebase: Cloud Firestore and Authentication |

## Project structure

```
mobile/     Flutter app
backend/    Node.js API, nutrition data (data/food_items.json) and import script
ai/         Recognition service (service.py), training scripts, model results
dataset/    Own food photos' labels, photo credits and pre-processing script
design/     Screen designs
docs/       Logo, screenshots, progress report and presentation
```

## Running it

**Backend**

```bash
cd backend
cp .env.example .env        # fill in the Firebase settings
npm install
npm start
```

**AI service** (needs `ai/model/nutrilens.keras`, kept outside the repository)

```bash
cd ai
pip install -r requirements.txt
python service.py           # http://127.0.0.1:5000, called by the backend
```

**Tests**

```bash
cd backend && npm test        # 11 unit tests
cd mobile && flutter test     # 30 tests: every screen on three phone sizes, and logging
```

**Mobile app**

```bash
cd mobile
flutter pub get
flutter run
```

The app needs your own `google-services.json` from Firebase in `mobile/android/app/`. Keys and service-account files are not in this repository.
