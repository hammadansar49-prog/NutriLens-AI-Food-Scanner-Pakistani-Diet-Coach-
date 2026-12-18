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

No public dataset has nihari, karahi or aloo gosht.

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
| **Final (in the app)** | **EfficientNetB0** | **48** | **100,139** | **88.2%** | **96.3%** |

**MobileNetV2 vs EfficientNetB0:** on the same data, EfficientNetB0 was 8.8 points more
accurate, while MobileNetV2 was about 1.5 times faster. EfficientNetB0 was chosen.

**Why 48 dishes:** the app is for Pakistani users. Dishes like sushi or tacos are not
needed, and with fewer dishes the model has fewer look-alikes to confuse. Accuracy went
from 70.6% to 88.2%, and the photo count stays above 1 lakh.

Final run: train 78,087, validation 9,551, test 12,501 (photos the model never saw).
Head: dropout, dense 1024 ReLU, dropout, softmax, label smoothing 0.1, class weights.
Validation accuracy 89.4%.

## Final model, accuracy per dish (test photos)
- **90% and above:** falooda 99%, besan laddu 98%, rasgulla 97%, jalebi 97%, palak paneer 96%,
  gulab jamun 96%, grilled sandwich 95%, puri bhaji 95%, chole bhature 94%, chocolate cake 94%,
  kofta 93%, pizza 93%, dal khichdi 93%, pani puri 92%, chai 92%, kathi rolls 91%, biryani 90%
- **80 to 90%:** naan 90%, chaas 90%, bhindi masala 90%, seekh kebab 88%, paratha 88%,
  french fries 87%, chicken curry 86%, samosa 86%, chicken wings 85%, rajma chawal 85%,
  omelette 85%, club sandwich 85%, roti 84%, donuts 84%, hamburger 84%, fish curry 83%,
  gajar ka halwa 83%, anda curry 83%, ice cream 83%, fried rice 82%, pakoda 82%, kulfi 82%
- **70 to 80%:** papdi chaat 80%, chana masala 79%, kheer 79%, spring rolls 79%, aloo gobi 76%, daal 74%
- **Weak:** phirni 60%, aloo mutter 57%, nihari 0% (only 7 photos)

The full list (photos and accuracy per dish) is in `ai/model/metrics.json`;
the 48 dishes are in `ai/classes_pk.txt`.

## Files
| File | What it is | In git |
|---|---|---|
| `ai/train_large.py` | Feature extraction and training (`features <model>`, `train <model> [classes_pk.txt]`) | Yes |
| `ai/classes_pk.txt` | The 48 dishes | Yes |
| `ai/model/metrics.json`, `ai/model/labels.txt` | Results and labels of the app's model | Yes |
| `ai/model/nutrilens.keras` (35 MB) | The app's model (copy of `nutrilens-efficientnetb0-classes_pk.keras`) | **No: laptop only, keep a backup** |
| `ai/model/nutrilens-old-mobilenetv2-6class.keras` | The earlier 6-dish model | No |
| `ai/features/` | Saved features (MobileNetV2: Food121 complete, Khana partly) | No |
| `backend/src/meals.js` | Links model labels to food items | Yes |

## Backend change
Model labels newly linked to food items that were already in the database: kofta,
fish curry, chana masala, chicken curry (offered as karahi, korma or aloo gosht for
the user to choose) and rajma chawal (lobia and plain rice). No nutrition value was added.

## Still to do
1. Test the whole app on the phone with the new model: photo, recognition, correction,
   log, graphs (FR-05 to FR-15).
2. Nutrition values for the new dishes (jalebi, samosa, pizza and others), from real sources only.
3. Own photos of nihari, karahi and aloo gosht (300 to 500 each).
4. The confidence score is lower now (label smoothing). The app's "please check" level
   (`LOW_CONFIDENCE = 0.6` in `meals.js`) may need changing; the document gives no number.
5. Better accuracy (80 to 85% on all dishes, 90%+ on 48) needs fine-tuning on a GPU, for example
   Google Colab. Colab is not in the document, so ask the user first.
