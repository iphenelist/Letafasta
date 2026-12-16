# Letafasta

<p align="center">
  <img src="assets/images/app_icon.png" alt="Letafasta Logo" width="120" />
</p>

<p align="center">
  <strong>A delivery marketplace built for Tanzania</strong><br/>
  Connecting customers, local shops, and drivers in real time.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter" />
  <img src="https://img.shields.io/badge/Supabase-Backend-3ECF8E?logo=supabase" />
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS-lightgrey?logo=android" />
  <img src="https://img.shields.io/badge/Currency-TZS-blue" />
</p>

---

## Overview

Letafasta is an Android-first (iOS-ready) Flutter application that enables customers to browse local shops, order items, and track deliveries live. Shop owners manage their inventory and incoming orders from a dedicated shell, while drivers accept jobs and update delivery status in real time.

---

## Features

### Customer
- Browse items from open shops with category filters and search
- View item details, shop info, and rate shops directly from the item page
- Add to cart, checkout with delivery location, and choose vehicle type
- Live order tracking with real-time status updates
- Order history and in-app notifications

### Shop / Supplier
- Shop profile setup with photo, location pin, and category
- Item management — add, edit, toggle availability, and upload photos
- Incoming orders dashboard with driver assignment
- Sales chart (last 7 days)
- Open/closed toggle visible to customers in real time

### Driver
- Browse and accept available delivery jobs
- Update order status (picked up → on the way → delivered)
- Earnings overview
- Vehicle type and number plate profile

---

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter 3.x (Dart) |
| Backend | Supabase (Postgres, Auth, Storage, Realtime) |
| State management | Flutter Riverpod |
| Navigation | go_router 14 (StatefulShellRoute) |
| Maps | flutter_map + OpenStreetMap tiles |
| Image caching | cached_network_image |
| Push notifications | Supabase Realtime (notification rows) |

---

## Project Structure

```
lib/
├── core/
│   ├── router/          # GoRouter config + auth redirect
│   ├── supabase/        # Supabase client singleton
│   ├── theme/           # AppColors, AppTheme
│   └── utils/           # Currency formatter, snackbar helpers
├── features/
│   ├── auth/            # Splash, Login, Register
│   ├── customer/        # Home feed, item detail, cart, checkout, tracking
│   ├── shop/            # Dashboard, items, orders, sales, shop profile
│   ├── driver/          # Jobs, active delivery, earnings, driver profile
│   └── notifications/   # Alerts screen
supabase/
└── migrations/          # Ordered SQL migrations (001 → 005)
```

---

## Roles & Routing

| Role | Home route | Shell tabs |
|---|---|---|
| Customer | `/customer` | Home · Cart · Orders · Alerts · Profile |
| Shop | `/shop` | Dashboard · Orders · Items · Sales · Profile |
| Driver | `/driver` | Jobs · Earnings · Profile |

Role is stored in the `profiles` table and read on login to redirect to the correct shell.

---

## Order Status Flow

```
placed
  ├── accepted
  │     └── driver_assigned
  │               └── picked_up
  │                     └── on_the_way
  │                               └── delivered
  └── rejected / cancelled
```

Status transitions are enforced by a Postgres trigger. Each change auto-inserts a notification row; Supabase Realtime delivers it live to the relevant user.

---

## Getting Started

### 1. Supabase

1. Create a project at [supabase.com](https://supabase.com).
2. Run the migrations **in order** via the SQL editor:
   ```
   supabase/migrations/001_initial_schema.sql
   supabase/migrations/002_rls.sql
   supabase/migrations/003_create_profile_fn.sql
   supabase/migrations/004_storage_buckets.sql
   supabase/migrations/005_nullable_rating_order.sql
   ```
3. Go to **Storage** and create two **public** buckets: `shop-photos` and `item-photos`.
4. Enable **Email Auth** in Authentication → Providers.

### 2. Environment

Create a `.env` file in the project root:

```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key
```

### 3. Run

```bash
flutter pub get
flutter run
```

---

## Notes

- All prices are in **TZS** (Tanzanian Shilling). The `formatTzs()` utility formats them with thousands separators.
- The app is in English. Wrap strings in `AppLocalizations` to add Swahili support.
- **iOS**: add `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, and `NSLocationWhenInUseUsageDescription` to `ios/Runner/Info.plist`.
- **Android**: `minSdkVersion 21` required in `android/app/build.gradle`.
- Shop owners must save their shop profile before they can add items.
- Shops only appear in the customer feed when their **is_open** toggle is ON (set from the shop Dashboard tab).

---

## Contributing

Pull requests are welcome. For major changes please open an issue first to discuss what you would like to change.

---

## Legal

- [Privacy Policy](PRIVACY_POLICY.md)
- [Terms of Service](TERMS_OF_SERVICE.md)

---

## License

MIT © Letafasta
