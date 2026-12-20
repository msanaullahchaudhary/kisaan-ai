<p align="center">
  <img src="docs/app_icon.png" width="120" alt="Kisaan AI icon">
</p>

<h1 align="center">Kisaan AI · کسان اے آئی</h1>

<p align="center">
  Offline tomato leaf disease diagnosis for Pakistani farmers, with Grad-CAM heatmaps and Urdu/English advice.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter" alt="Flutter">
  <img src="https://img.shields.io/badge/Dart-3-0175C2?logo=dart" alt="Dart">
  <img src="https://img.shields.io/badge/TensorFlow%20Lite-on--device-FF6F00?logo=tensorflow" alt="TensorFlow Lite">
  <img src="https://img.shields.io/badge/Android-8.0%2B-3DDC84?logo=android" alt="Android">
  <img src="https://img.shields.io/badge/works-offline-2E7D32" alt="Offline">
  <img src="https://img.shields.io/badge/language-Urdu%20%7C%20English-8D6E63" alt="Urdu and English">
</p>

---

## About

Kisaan AI is a mobile app that checks a tomato leaf for disease. You take a photo of one leaf, and the app tells you which disease it has and what to do about it.

It is made for tomato farmers in Pakistan. Many farmers can't reach an agriculture expert in time, so diseases are found late or treated with the wrong spray. This app gives them a quick first check on their own phone, without internet.

This is my BS Final Year Project.

- **Student:** Muhammad Sanaullah Chaudhary (SAP 40548), BSCS
- **Supervisor:** Mr. Anees Tariq
- **Faculty of Computing, Riphah International University, Islamabad**

## Features

**Diagnosis**
- 9 classes: early blight, late blight, Septoria leaf spot, bacterial spot, leaf mold, yellow leaf curl virus, mosaic virus, healthy, and *not a tomato leaf*
- Runs fully on the phone (TensorFlow Lite, 6 MB model)
- Grad-CAM heatmap showing where the model looked
- Estimated affected area and severity (mild / moderate / severe)
- Photo quality check (too dark, too bright, blurry) before the model runs
- "Not sure" instead of guessing when confidence is below 70%
- *Check 3 leaves*: averages the model's answers over up to three photos of one plant

**Explaining the result**
- Treatment, precautions and a pesticide safety note for every disease
- *Compare with example photos*: the farmer's photo next to typical examples of the disease
- *Listen*: reads the result aloud (Urdu or English, phone's text-to-speech)
- *Was this result right?*: farmers' corrections are saved as new training data

**Following plants over time**
- *My plants*: save plants with planting date (age) and place
- Progress chart of the affected area across scans, with "getting better / worse"
- PDF progress report shared through WhatsApp, email or Bluetooth
- Check-up reminders (3 days after a disease, 7 days when healthy)

**Farm tools**
- *Kisaan bot*: offline Urdu/English helper for common questions and "my last result"
- *Spray diary*: waiting days from the pesticide label, with a "safe to harvest" countdown and notification
- *Fertilizer calculator*: nutrient dose to bags of DAP, urea and SOP, for acres or kanals
- *Weather risk* (online): 7-day blight risk from the Open-Meteo forecast
- *Send to agriculture officer*: share the heatmap and result

**App**
- Urdu (right-to-left) and English, chosen on first launch
- Sign-in with email and password (Firebase), or continue without an account
- Large text mode, green farm theme, sample photos for demos

## Model results

MobileNetV3 trained in stages with transfer learning on about 26,500 leaf images (lab and field). Final model: stage 9.

| Test set | Photos | Accuracy |
|---|---:|---:|
| Lab test (PlantVillage style) | 2,261 | 97.9% |
| Held-out field photos | 1,445 | 92.7% |
| Field photos where the model is confident (≥ 0.7, 86% of photos) | — | 97.8% |
| PlantDoc (cleaned internet photos) | 61 | 50.8% |
| Non-tomato photos correctly rejected | — | 87.8% |
| Unseen plants (grape, cherry) rejected | — | 81.7% |

PlantDoc is small and noisy, so its number moves a lot with a few photos. Field accuracy is the main target (goal: 85%).

## How it works

```mermaid
flowchart LR
    A[Photo of one leaf] --> B[Quality check<br/>brightness, blur]
    B --> C[Resize to 288 x 288]
    C --> D[TFLite MobileNetV3<br/>on the phone]
    D --> E[9 class probabilities]
    D --> F[Feature maps 9 x 9 x 960]
    E --> G{Confidence ≥ 0.7?}
    G -- yes --> H[Diagnosis + advice]
    G -- no --> I[Not sure: retake photo]
    F --> J[Grad-CAM heatmap<br/>+ affected area]
    J --> H
    H --> K[(SQLite history<br/>and plants)]
```

Because the model ends with global average pooling and one dense layer, Grad-CAM needs no gradients: each grid cell's score is the sum of its 960 feature values times the chosen class's weights, with negatives set to zero. This matches standard Grad-CAM (average difference 0.0001) and is fast enough for a phone.

## Project structure

```
kisaan-ai/
├── lib/                     # Flutter app (Dart), one job per file
│   ├── main.dart            # starts the app, picks the first screen
│   ├── classifier.dart      # runs the TFLite model
│   ├── heatmap.dart         # Grad-CAM heatmap + affected area
│   ├── scan_flow.dart       # one photo, 3 leaves or a sample photo
│   ├── result_screen.dart   # result, advice, feedback, share
│   ├── ...                  # plants, bot, sprays, weather, sign-in, theme
│   └── strings.dart         # all Urdu and English text
├── assets/
│   ├── model/               # kisaan_v9_cam_fp16.tflite + config (class names, Grad-CAM weights)
│   ├── advice.json          # treatment and precautions, Urdu + English
│   ├── faq.json             # Kisaan bot questions and answers
│   ├── examples/            # example photos for "Compare"
│   └── demo/                # sample photos for demo mode
├── android/                 # Android project settings, icon, permissions
├── training/                # Colab notebooks: data download, cleaning, first training stages
├── docs/
│   └── CODE_GUIDE.md        # what every file does + viva questions
└── tools/windows/           # check_setup.bat, build_apk.bat, install_ndk.bat
```

## Getting started

Requirements: Flutter 3.50+, Android SDK, an Android phone (8.0 or newer).

```bash
git clone https://github.com/msanaullahchaudhary/kisaan-ai.git
cd kisaan-ai
flutter pub get
flutter analyze lib
flutter build apk --release        # APK in build/app/outputs/flutter-apk/
flutter install --release          # with a phone connected by USB
```

On Windows, the scripts in `tools/windows/` do the same with a double-click and write a log file.

**Optional online sign-in:** create a Firebase project with Email/Password sign-in, then run `flutterfire configure`. Until then the app keeps the farmer's name and phone on the device only.

## Training notebooks

The `training/` folder has the Google Colab notebooks used to build the model: downloading and cleaning the datasets, the train/validation/test split, and the first training stages of MobileNetV3. The trained model is exported to TensorFlow Lite and saved in `assets/model/`.

## Datasets

Training and testing used public datasets: PlantVillage, PlantDoc, the Tomato Leaf Disease Dataset in Pakistan (Sukkur IBA), Netrokona University (Bangladesh), CCMT (Ghana), SLIF-Tomato (Sri Lanka), the Taiwan tomato leaves dataset, and Imagenette for non-plant photos. All were cleaned and checked for duplicates between training and test sets. Full citations are in the project report.

Example and sample photos in the app are from PlantVillage (Hughes and Salathé, 2015).

## Limitations

- Tomato leaves only; one leaf per photo works best
- Affected area and severity are estimates from the heatmap, not measurements
- Root and stem diseases (such as Fusarium wilt) cannot be seen on a leaf photo
- The weather risk is a simple guide and needs internet
- The app is a decision aid and does not replace an agriculture officer

## Future work

- Leaf miner (*Tuta absoluta*) as a new class
- Phone number sign-in with OTP
- More crops, and a cloud model update service
- Retraining with farmers' corrected photos

## License

Code is released under the [MIT License](LICENSE). The example photos keep the license of the PlantVillage dataset.
