# Southsea Cinema

Southsea Cinema is a Flutter app for browsing films, selecting tickets, managing an order, and saving bookings locally.

## Features

- Browse the current film catalogue, loaded from `assets/data/movies.json`, with poster images from `assets/images/`.
- Open a film listing to view its synopsis, age rating, runtime, screening time, and ticket price.
- Select between zero and five tickets and add a selection to the order.
- Review the in-memory basket, remove items, and see the ticket subtotal, service charge, and total.
- Check out to save a numbered booking to the device's SQLite database. Past bookings are shown on the basket screen.
- Save profile details and newsletter preference from Settings.
- Choose light or dark mode from Settings. The app starts in dark mode by default, and the selected theme is saved locally.

Profile and theme preferences use `SharedPreferencesAsync`. The basket is held in memory; completed bookings are stored in SQLite.

## Supported platform

The app currently supports **Android devices and Android emulators only**. On web, iOS, and desktop platforms, it displays a message that Android is required.

## Requirements

- Flutter SDK installed and available on your `PATH`.
- Dart SDK version 3.0.0 or later, as specified in `pubspec.yaml`.
- Android SDK/toolchain configured.
- An Android emulator running or an Android device connected for launching the app.

Check your Flutter and Android setup with:

```bash
flutter doctor
```

## Setup and run

From the project directory, fetch the dependencies:

```bash
flutter pub get
```

List available devices:

```bash
flutter devices
```

Run the app on an Android device or emulator, replacing `<android-device-id>` with an ID from the device list:

```bash
flutter run -d <android-device-id>
```

## Tests

Run the complete test suite:

```bash
flutter test
```

To run a focused test file:

```bash
flutter test test/main_test.dart
```

## Screenshots

### Home screen

> Screenshot placeholder — add the Home screen image here.

### Movie listing

> Screenshot placeholder — add the Movie Listing image here.

### Basket

> Screenshot placeholder — add the Basket image here.

### Settings

> Screenshot placeholder — add Settings images here, showing both light and dark modes.

## Project structure

```text
southsea_cinema/
├── assets/
│   ├── data/
│   │   └── movies.json
│   └── images/
├── lib/
│   ├── database/
│   │   └── cinema_db.dart
│   ├── models/
│   │   ├── basket_item.dart
│   │   ├── booking.dart
│   │   ├── movie.dart
│   │   └── user_settings.dart
│   ├── repositories/
│   │   ├── basket_repository.dart
│   │   └── movie_repository.dart
│   ├── theme/
│   │   └── app_theme.dart
│   ├── views/
│   │   ├── basket_screen.dart
│   │   ├── home_view.dart
│   │   ├── movie_listing.dart
│   │   └── settings_screen.dart
│   ├── widgets/
│   │   ├── basket_button.dart
│   │   ├── movie_card.dart
│   │   ├── nav_drawer.dart
│   │   └── primary_button.dart
│   ├── constants.dart
│   └── main.dart
├── test/
│   ├── database/
│   ├── models/
│   ├── repositories/
│   ├── views/
│   ├── widgets/
│   └── main_test.dart
├── pubspec.yaml
└── README.md
```
