# Kisaan AI app: code guide (for the viva)

The app has 29 small files in `lib/`. Each file does one job. Version 1.0 had 10 files; version 1.1 adds My plants, progress reports, severity, reminders, Urdu voice, the Kisaan bot, the fertilizer calculator and sign-in. The old files are kept in `old_code/`.

## How the app works, in order

1. **language_screen.dart** (first time only) asks Urdu or English.
2. **main.dart** starts the app. It loads the AI model, the advice, the bot's questions and the saved language, starts reminders and accounts, then opens the Welcome screen (first time) or the Home screen.
3. **sign_in_screen.dart** (first time): create an account, sign in, reset a forgotten password, or continue without an account.
4. **home_screen.dart** has the big scan buttons and buttons for My plants, Past scans, Ask Kisaan bot and the Fertilizer calculator.
5. **scan_flow.dart** does one scan:
   1. get the photo
   2. check its quality (`quality.dart`)
   3. run the model (`classifier.dart`, which uses `heatmap.dart`)
   4. save the scan (`history_db.dart`), linked to a plant if there is one
   5. for a plant, set the next check-up reminder (`reminders.dart`)
   6. open the Result screen
6. **result_screen.dart** shows the heatmap, the result, confidence, affected area, severity and advice, with a Listen button.
7. **plants_screen.dart** and **plant_screen.dart**: save plants, scan them over time, see the progress chart and share a PDF report.

## What each file does

| File | Job | Key idea to explain |
|---|---|---|
| language_screen.dart | First screen | Choose Urdu or English once; the whole app follows (Urdu = right-to-left) |
| main.dart | Starts the app | Loads everything; Urdu is right-to-left |
| app_state.dart | Shared data | `ValueNotifier` redraws screens when the language changes |
| sign_in_screen.dart | Welcome / sign in | Email + password, forgot password, guest |
| auth.dart | Accounts and profile | Firebase only if real keys exist; otherwise an offline profile |
| firebase_options.dart | Firebase keys | Placeholders until `flutterfire configure` is run |
| home_screen.dart | First screen | Big buttons; language and account buttons |
| scan_flow.dart | Scanning | One photo, 3 leaves combined (average of the 9 probabilities), or a sample photo; then quality, model, save, reminder, result |
| classifier.dart | Runs the AI model | Resize to 288 x 288, run TFLite, pick the top class |
| heatmap.dart | Grad-CAM + affected area | score = sum(feature x weight), ReLU; area = hot cells / 81 |
| severity.dart | Mild / moderate / severe | Below 15%, 15-35%, above 35% |
| quality.dart | Photo check | Brightness = average grey; blur = variance of the Laplacian |
| history_db.dart | Saves data | SQLite tables `scans` and `plants`; database version 2 |
| result_screen.dart | Shows the answer | 3 cases: diagnosis, not tomato, not sure (below 70%) |
| history_screen.dart | Past scans | Reads the database, swipe to delete |
| plants_screen.dart | My plants list | Add a plant: name, place, planting date (for age) |
| plant_screen.dart | One plant | Latest result, trend, chart, scan, share report |
| progress_chart.dart | Line chart | Drawn with CustomPainter, one dot per scan |
| report_pdf.dart | PDF report | `pdf` package makes it; `share_plus` opens the share menu |
| reminders.dart | Check-up reminders | 3 days if sick, 7 days if healthy; one reminder per plant |
| voice.dart | Read aloud | Phone's text-to-speech, `ur-PK` or `en-US` |
| chat_screen.dart | Kisaan bot | Keyword matching over faq.json + advice.json; greets by name; treatment + precautions + example photo; "My last result" |
| compare_screen.dart | Compare with pictures | Farmer's photo next to two example photos and the signs to look for; flip through other diseases |
| fertilizer_screen.dart | Fertilizer calculator | Dose in kg -> bags of DAP, urea, SOP |
| spray_screen.dart | Spray diary | Each spray + label waiting days -> "safe to harvest on ..." and a notification that day |
| weather_screen.dart | Weather risk (online) | Open-Meteo 7-day forecast; Smith Period rule (min temp 10 C+ and 11+ hours at 90%+ humidity) for late blight |
| demo_screen.dart | Sample photos | Built-in photos run through the real model, not saved; for demos when there is no leaf |
| strings.dart | All app text | `tr(key, lang)` gives English or Urdu |
| theme.dart | The app's look | Green farm colours, rounded cards and big buttons in one place; `GreenHeader` is the green top box |

## Questions the panel may ask

**Why does the app work without internet?**
The model file (`kisaan_v9_cam_fp16.tflite`, 6 MB) is inside the app, and TensorFlow Lite runs it on the phone. Plants, reminders, the bot, voice and the calculator are offline too. Only online sign-in needs internet.

**What is TensorFlow Lite?**
A small version of TensorFlow made for phones. We trained the model in Keras in Colab, then converted it to a `.tflite` file with float16 weights to make it smaller.

**What does the model output?**
Two things: 9 probabilities (one per class, adding up to 1) and the feature maps (a 9 x 9 grid with 960 numbers per cell). The app picks the class with the highest probability.

**How is the heatmap made without gradients?**
The model ends with Global Average Pooling and one Dense layer. For this design, Grad-CAM is just: for each grid cell, multiply the 960 feature values by the chosen class's 960 weights and add them up, then set negatives to 0. We checked in Colab that this matches normal Grad-CAM (average difference 0.0001).

**How do you get the affected area and severity?**
From the same heatmap. We count the grid cells whose score is at least half of the highest score and divide by all 81 cells. A healthy leaf counts as 0. Below 15% is mild, 15-35% moderate, above 35% severe. It is an estimate of where the disease shows, not an exact measurement of the spots, and the app says so.

**How does the app explain a result with pictures?**
The Compare screen puts the farmer's own photo next to two typical example photos of the disease (from PlantVillage) and lists the signs to look for. The farmer can tap other diseases to compare if they doubt the result. The bot also shows an example photo with every disease answer.

**How does "Check 3 leaves" work?**
The farmer picks up to 3 photos of the same plant. The model runs on each one, and the app averages the 9 probabilities. The class with the highest average wins. One unclear leaf matters less this way, so the answer is more reliable.

**What happens when the farmer says a result was wrong?**
The app asks what it really is and saves that answer with the plain photo in the database (`feedback` column). These corrected photos are new labelled data for training the next model version. This is called a human-in-the-loop or active learning approach.

**How does the weather risk work?**
It downloads a free 7-day forecast (Open-Meteo, needs internet). A day with a minimum temperature of 10 C or more and at least 11 hours of humidity at 90% or more is a "Smith Period" day, a rule used for late blight warnings in the UK. Two such days in a row is high risk, one is medium. Warm, wet days (24-29 C with rain) are medium risk for early blight. It is a simple guide, not a guarantee.

**How does the progress report work?**
Scans of a saved plant are stored with its `plant_id`. Reading them oldest first gives the chart of affected area over time. "Getting better" means the latest area is more than 5 points lower than the first. Only confident tomato results are added to a plant, so "not sure" photos never spoil the chart.

**How are reminders made?**
`flutter_local_notifications` schedules a notification on the phone itself: 3 days after a sick result, 7 days after a healthy one. The plant's id is the notification id, so a new scan replaces the old reminder.

**How does the Kisaan bot work? Is it real AI?**
It is an offline helper, not a large language model. Each question has keywords in English and Urdu. The bot counts how many keywords of each question appear in the farmer's message and shows the best answer. Disease answers are built from the same advice file as the Result screen, so they always agree. A cloud chatbot is future work, because it needs internet.

**Why email sign-in and not phone OTP?**
Firebase email sign-in is free and has "forgot password" built in. Phone OTP needs Firebase's paid plan, so it is future work. The farmer's phone number is still saved in the profile and printed on reports.

**How is the fertilizer calculated?**
DAP gives all the phosphorus (46% P2O5) and some nitrogen (18% N). Urea (46% N) gives the rest of the nitrogen. SOP (50% K2O) gives the potash. The starting dose is a textbook dose for tomato; the farmer types in the dose from a soil test or the agriculture officer.

**What is the confidence threshold?**
0.7 (70%). Below that, the app says "Not sure, please take a clearer photo". On held-out field photos, when the model is confident it is right 97.8% of the time.

**How do you check for a blurry photo?**
We compute the Laplacian (4 x centre pixel minus its 4 neighbours) at every pixel. Sharp photos have strong edges, so these values vary a lot. If the variance is below 40, the photo is blurry.

**Why is the input not normalised in the app?**
The model has its own normalisation layer, so the app passes raw 0-255 pixel values, exactly like in training.

## Packages used (pubspec.yaml)

| Package | What for |
|---|---|
| flutter_litert | Runs the .tflite model (LiteRT, the new name of TensorFlow Lite; replaces tflite_flutter) |
| image_picker | Camera and gallery |
| image | Resizes photos and draws the heatmap |
| sqflite | Database for scans and plants |
| path_provider, path | Folders for pictures and reports |
| shared_preferences | Language, name and phone |
| flutter_local_notifications, timezone | Check-up reminders |
| flutter_tts | Reads results aloud |
| pdf | Makes the PDF report |
| share_plus | Share menu (WhatsApp, email, Bluetooth) |
| firebase_core, firebase_auth | Online sign-in (only when set up) |
