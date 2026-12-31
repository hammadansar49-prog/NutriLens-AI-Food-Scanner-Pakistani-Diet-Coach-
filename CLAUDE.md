# NutriLens FYP: rules for Claude

## Rule #1 (user's explicit warning, mandatory)
**Follow only the plan in `asim final okok.docx`. Add nothing of your own.**

- Build only features, screens, modules, database fields and technologies the document describes.
- Before any work, check which part of the document it comes from (FR, use case, table or figure).
- If something is not in the document, do not add it. If the work truly cannot be done without it, stop, tell the user it is not in the document and why it is needed, and wait for their yes.
- Where the document gives alternatives or is silent or contradictory, do not decide silently: tell the user.

## Technologies (Tables 3.2 and 3.15)
- Mobile app: Flutter (Dart), Android and iOS
- Backend: Node.js (JavaScript), RESTful API, JSON over HTTPS. No Express: it is not in the document
- AI service: Python, TensorFlow or PyTorch; CNN with transfer learning (MobileNetV2 and EfficientNet are the document's candidates)
- Database: Firebase or MongoDB (user chose Firebase: Cloud Firestore, 2026-12-03)
- IDE: Visual Studio Code

## 40% scope (Table 4.2)
- Completed per the document: requirements and literature review, system design, interface prototype, environment setup
- In progress, the implementation work for this stage:
  - Mobile app: authentication, profile and camera screens
  - Backend API and database schema: authentication and user profile services
  - Pakistani food image dataset: collection, labeling, pre-processing
  - Localized nutrition database: compiling nutrient values
- Planned, do not build at this stage: CNN training, portion estimation and nutrition analysis, recommendation engine and alerts, insights, testing and deployment

## AI model status (read first)
- `docs/ai-model-progress.md` records the AI work of 2026-12-18, 19 and 31: datasets (253,027 photos downloaded), the MobileNetV2 vs EfficientNetB0 comparison, and the final model (EfficientNetB0, 50 dishes, 100,901 photos, 87.6% test accuracy) with what is still to do
- Datasets, features and `.keras` models are on the laptop only, not in git

## Reference points
- Functional requirements: Table 3.3 (FR-01 to FR-15); use cases UC-01 to UC-11
- Screens: Figures 4.2 to 4.5. Database: Table 3.17 and Figure 4.12 (ERD)
- Use no fake AI results or made-up nutrition values
