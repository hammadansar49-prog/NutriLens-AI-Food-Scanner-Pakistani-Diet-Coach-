<p align="center">
  <img src="docs/logo-banner.png" alt="NutriLens: Snap your food. Know your nutrition." width="720">
</p>

# NutriLens: AI food scanner and diet coach for Pakistani cuisine

NutriLens is a mobile app that recognises Pakistani dishes from a photo, works out their calories and nutrients, and gives the user personal diet advice and health alerts. Popular apps such as MyFitnessPal and Google Fit are built around Western food and miss home-cooked meals like biryani, nihari and daal. NutriLens is built for them.

This is a Final Year Project. The repository holds the first **40%** of the work: the parts that are built and working. The remaining **60%** already has its screens and buttons in the app, marked **Coming soon**.

- 📄 [Progress report (PDF)](docs/NutriLens-Progress-Report.pdf)
- 📊 [Presentation (PowerPoint)](docs/NutriLens-Presentation.pptx)

---

## How it works

| 1. Snap | 2. Recognise | 3. Measure | 4. Guide |
|---|---|---|---|
| Take or upload a photo of the meal | A CNN model identifies the Pakistani dish | Portion size, calories, protein, carbs and fat | Insights, diet tips and health alerts |
| ✅ Working | 🔜 Coming soon | 🔜 Coming soon | 🔜 Partly working |

## Progress

| Work item | Status |
|---|---|
| Requirements, literature review, system design, interface prototype | ✅ Done |
| Development environment (Flutter, Node.js, Python, Firebase) | ✅ Done |
| Mobile app: authentication, health profile, camera | ✅ Working |
| Backend API and database schema | ✅ Working |
| Pakistani food image dataset (6 dishes, 209 photos) | 🟡 In progress |
| Localized nutrition database (8 food items) | 🟡 In progress |
| CNN training, portion and nutrition analysis | 🔜 Coming soon |
| Daily log, recommendations, health alerts | 🔜 Coming soon |
| Testing and deployment | 🔜 Final phase |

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

## Screens: working now (40%)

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
  - "Hi, name" greeting with the bell for alerts (Coming soon).
  - A week strip of dates. Future dates are dimmed and cannot be opened.
  - A ring showing calories left against the daily target, with protein, carbs and fat bars.
  - Today's meals.
  - A floating bottom bar: Home, Insights, the green **Scan** button, Diet coach (Coming soon) and Profile.
- **Health profile:** age, height (cm or ft) and weight on scroll-wheel pickers, plus gender, health conditions (diabetes, hypertension), vegetarian or not, and goal (weight loss or muscle gain). The daily calorie target is worked out from these. (FR-03)
- **My account:** profile photo, name and email, with links to change password and the health profile.
- **Change password:** current and new password. Forgot password sends a reset email.
- **Scanner:** a dark full-screen camera with white scan corners and a moving green scan line. It shows hints such as "Point the camera at your food", auto-captures when the plate is steady, and has a gallery button. (FR-04)
- **Insights:**
  - Tiles for daily target, BMI and weight.
  - Rounded candle bars of meals scanned in the last 7 days.
  - Calorie and macro charts stay empty until food recognition is ready. No made-up numbers are shown.

## Screens: coming soon (60%)

<table>
<tr>
<td align="center" width="25%"><img src="docs/screens/result.png" width="190"><br><b>Food result</b></td>
<td align="center" width="25%"><img src="docs/screens/dailylog.png" width="190"><br><b>Daily log</b></td>
<td align="center" width="25%"><img src="docs/screens/coach.png" width="190"><br><b>Diet coach</b></td>
<td align="center" width="25%"><img src="docs/screens/alerts.png" width="190"><br><b>Health alerts</b></td>
</tr>
</table>

- **Food result** (FR-05 to FR-09): the food photo, the recognised dish with a confidence bar, "Change food", Small / Medium / Large portion with a gram adjuster, and a calories, protein, carbs and fat card.
- **Daily log** (FR-10, FR-11): eaten, target and left at the top, then Breakfast, Lunch, Dinner and Snack sections.
- **Diet coach** (FR-13): a green "Today's focus" card and personal suggestions based on the profile and meals.
- **Health alerts** (FR-14, FR-15): calorie target crossed, high fat intake and meal reminders.

Each of these carries a **Coming soon** tag. Tapping one in the app shows: *"This feature will be added in the next stage of NutriLens."*

---

## Technology

| Part | Technology |
|---|---|
| Mobile app | Flutter (Dart), Android and iOS |
| Backend | Node.js, REST API, JSON over HTTPS |
| AI service | Python, CNN with transfer learning (MobileNetV2 / EfficientNet) |
| Database | Firebase: Cloud Firestore and Authentication |

## Project structure

```
mobile/     Flutter app
backend/    Node.js API, nutrition data (data/food_items.json) and import script
dataset/    Pakistani food image labels, photo credits and pre-processing script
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

**Mobile app**

```bash
cd mobile
flutter pub get
flutter run
```

The app needs your own `google-services.json` from Firebase in `mobile/android/app/`. Keys and service-account files are not in this repository.
