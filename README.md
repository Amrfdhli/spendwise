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
6. **Demo mode** — the 🐛 icon on Home seeds 3 weeks of realistic demo data for a convincing presentation.

## Tech

- **Flutter** (Android, offline-first)
- **sqflite** local database — no account, no cloud, data never leaves the phone
- **fl_chart** leak charts, **flutter_local_notifications** for hold-expired alerts
- Rule-based insight engine (no API keys, deterministic, free)
- Currency: RM (MYR)

## Build & run

```bash
flutter pub get
flutter run            # on a connected device/emulator
flutter build apk --release
```

APK output: `build/app/outputs/flutter-apk/app-release.apk`

## Install on your friend's phone (demo)

1. Copy `app-release.apk` to their phone (WhatsApp/Telegram/USB all work).
2. Open the APK → allow "Install from unknown sources" when prompted.
3. Open SpendWise, tap the 🐛 icon once to load demo data, then walk them through
   the Impulse brake with something they've been eyeing. When they hit **Glad I skipped**,
   the coach updates instantly.

## Future (post-hackathon)

Cloud sync via Supabase, LLM chat coach layer, weekly notification reports, iOS build.
