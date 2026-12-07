# SpendWise 🛑💸

**Stop impulse purchases. Build your emergency fund.**

A hackathon project built for a friend whose biggest money problem is accidental, impulsive
spending on things they don't actually need. SpendWise puts a friction brake between the urge
and the purchase, and turns saved money into visible progress toward an emergency fund.

## The problem it solves

| Friend's pain | SpendWise fix |
|---|---|
| Buys things accidentally on Shopee/TikTok at night | **Impulse brake**: any non-essential want goes on a 24-hour cooldown before purchase |
| Never knows where money disappears | **Quick expense tracker** + 30-day leak chart by category |
| Has zero savings habit | **Goals screen**: Emergency Fund pre-created, "move money aside" builds visible progress |
| No feedback, no motivation | **Rule-based Coach**: weekly leaks, trends, impulse wins, goal ETA — works fully offline |

## Feature tour

1. **Home** — spent today / last 7 days / total saved aside, live hold countdowns, goal progress, coach highlights.
2. **Expenses** — one-tap logging with category chips and a Needs toggle; pie chart of 30-day leaks.
3. **Impulse brake** — "Hold my purchase": item + price → 24h countdown card. After the cooldown
   the app asks *"Do you still want it?"* — **Glad I skipped** is recorded as money saved
   (and celebrated). Skipped purchases count as impulse wins.
4. **Goals** — create any goal, move money aside, watch the progress bar fill. Emergency Fund is created by default.
5. **Coach** — deterministic insights: biggest leak, week-over-week trend, impulse wins ("You resisted 4 purchases = RM135 saved"), and goal ETA.

## Tech

- **Flutter** (Android, offline-first)
- **sqflite** local database — no account, no cloud, data never leaves the phone
- **fl_chart** leak charts, **flutter_local_notifications** for hold-expired alerts
- Rule-based insight engine (no API keys, deterministic, free)
- Currency: RM (MYR)

## 📲 Install (no Flutter needed)

Download the ready-made APK from the [Releases page](https://github.com/Amrfdhli/spendwise/releases/latest):

1. On your Android phone, open [github.com/Amrfdhli/spendwise/releases/latest](https://github.com/Amrfdhli/spendwise/releases/latest) and download `app-release.apk`.
2. Open the APK → allow "Install from unknown sources" when prompted.
3. Open SpendWise and start logging expenses and holds — no account needed, everything stays on the device.

## Build from source (developers)

Requirements: [Flutter SDK](https://docs.flutter.dev/get-started/install) and Android SDK (installed via Android Studio).

```bash
flutter pub get
flutter build apk --release
```

The APK is generated at: `build/app/outputs/flutter-apk/app-release.apk`

## Install on your phone

1. Copy `app-release.apk` to the phone (WhatsApp/Telegram/USB all work).
2. Open the APK → allow "Install from unknown sources" when prompted.
3. Open SpendWise and start logging expenses and holds — no account needed, everything stays on the device.

## Future (post-hackathon)

Cloud sync via Supabase, LLM chat coach layer, weekly notification reports, iOS build.
