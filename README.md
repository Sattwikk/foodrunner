# RoutePulse — The Food Runner

Flutter + Firebase capstone: **Auth (3 roles)**, **Firestore** lifecycle, **Storage** (menu + proof), **FCM** (token + handlers), **weighted driver assignment** with explainable snapshots, **live map** (OpenStreetMap), **graduate** geohash prefilter + transactional accept.

## Submission checklist

| Requirement | Where |
|-------------|--------|
| Email/Password | Firebase Console + `AuthScreen` |
| Firestore + rules | Publish root `firestore.rules` |
| Storage + rules | Blaze plan if required; publish `storage.rules` |
| FCM | `main.dart`, `MessagingService` |
| Assignment engine | `lib/services/assignment_engine.dart` + tests |
| Graduate: geohash | `lib/services/geo_hash.dart`, prefilter in engine |
| Graduate: transaction + map | `assignment_transaction_service.dart`, `order_tracking_screen.dart` |
| Tests | `flutter test` |

## Setup

1. Firebase: Auth (email), Firestore, Storage, Messaging — one project linked to the app.
2. `flutterfire configure --android-package-name=com.example.project_2`
3. Paste `firestore.rules` and `storage.rules` into the Console → Publish.
4. `flutter pub get` → `flutter run`

**Storage upgrade:** If Console asks to upgrade for Storage, use Blaze for class-scale usage or rely on in-app “complete without photo” fallback until enabled.

## Demo (60s)

Restaurant: **Publish** listing → add menu → **Confirm** → **Dispatch**.  
Driver: **Available** → **Save location** → **Accept** → **Delivering** tab → complete.  
Customer: **Discover** → checkout → **Track order** → expand **Assignment scores**.

## Repo link

Align your submitted GitHub URL with your proposal (e.g. `foodrunner`).
