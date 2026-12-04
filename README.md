# Southsea Cinema

A Flutter app for browsing the films showing at Southsea Cinema & Arts Centre, adding tickets to a basket, and saving completed bookings. The app is set up for Android only.

## Features

- Browse the films, posters and screening times from the bundled film list.
- Choose up to five tickets for a film and see the subtotal before adding them to the basket.
- Review the basket, remove films, and buy tickets. A £4.00 service charge is added once to every basket.
- View past bookings with each film, its quantity and its line total. Bookings are stored locally in SQLite; the basket is held in memory.
- Save your address, email, patron number and email preference on the device, and switch between dark and light mode.

## Platform

The app runs on Android only, because it saves bookings in a SQLite database file on the device. Use an Android emulator or a physical Android device. Running it in a browser or on a desktop is not supported.

## Getting started

### Prerequisites

- [Flutter](https://docs.flutter.dev/get-started/install) with the Android toolchain set up.
- An Android emulator or device.
- Git.

### Clone

```bash
git clone https://github.com/NAA88/southsea_cinema.git
cd southsea_cinema
```

### Install dependencies

```bash
flutter pub get
```

### Run

Start an Android emulator or connect a device, then run:

```bash
flutter run
```

## Tests

Run the automated unit and widget tests with:

```bash
flutter test
```

These tests use in-memory and temporary file-backed SQLite databases and do not require an Android emulator. Running the app itself does require an Android emulator or device.

To measure test coverage, run `flutter test --coverage`. The report is written to `coverage/lcov.info`.

## Project structure

- `lib/models/` holds the data classes, such as `Movie`, `BasketItem`, `Booking`, `BookingItem` and `UserSettings`.
- `lib/repositories/` holds the film list and the in-memory basket.
- `lib/database/` holds the SQLite database for saved bookings.
- `lib/views/` holds the home, film, basket and settings pages.
- `lib/widgets/` holds the reusable button, the film card and the navigation drawer.
- `assets/` holds the film list in `data/movies.json` and the posters in `images/`.
- `test/` mirrors the folders in `lib/`.

## Screenshots

### Home

The home page lists each film with its poster, age rating, synopsis and screening time.

![The Southsea Cinema home page listing three films](images/home_screenshot.png)

### Basket

The basket shows the chosen films and the total, with past bookings below.

![The basket with two films and a list of past bookings](images/basket_screenshot.png)

### Light mode

The settings page switches the whole app between dark and light mode.

![The settings page in light mode](images/settings_light_screenshot.png)
