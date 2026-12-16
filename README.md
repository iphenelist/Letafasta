# Letafasta

Delivery marketplace for Tanzania — Flutter (Android-first, iOS-ready).

---

## Setup

### 1. Supabase project

1. Create a project at supabase.com.
2. Run migrations in order in the SQL editor:
   - `supabase/migrations/001_initial_schema.sql`
   - `supabase/migrations/002_rls.sql`
3. Create storage buckets **`shop-photos`** and **`item-photos`** (public read).
4. Enable **Phone Auth** in Authentication → Providers → Phone.

### 2. Firebase (FCM)

1. Create a Firebase project, add Android app package `com.letafasta`.
2. Download `google-services.json` → place in `android/app/`.

### 3. Environment

Edit `.env` in the project root:

```
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key
```

### 4. Run

```bash
flutter pub get
flutter run
```

---

## Roles

| Role | Route | Description |
|---|---|---|
| Customer | `/customer` | Browse, cart, checkout, live tracking, ratings |
| Shop | `/shop` | Items, orders, driver assignment, sales chart |
| Driver | `/driver` | Jobs, status updates, live location |

---

## Order status flow

```
placed → accepted → driver_assigned → picked_up → on_the_way → delivered
              ↘ rejected               ↘ cancelled
```

Transitions enforced by a Postgres trigger. Status changes auto-insert notification rows; Supabase Realtime delivers them live.

---

## Notes

- Prices in **TZS** (Tanzanian Shilling).
- Strings are English; wrap in `AppLocalizations` for Swahili.
- iOS: add `NSLocationWhenInUseUsageDescription` + `NSCameraUsageDescription` to `ios/Runner/Info.plist`.
- Firebase requires `minSdkVersion 21` in `android/app/build.gradle`.

---

## Getting Started (original Flutter docs)

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
