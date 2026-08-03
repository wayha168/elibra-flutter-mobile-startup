# E-Libra

School digital library Flutter app. Login and Home match the E-Libra Penpot Forest design (glassmorphism + multi-theme).

## Run

Add Flutter to PATH if needed (`C:\src\flutter\bin`), then:

```bash
flutter pub get
flutter run
```

Tip: on Windows, enable **Developer Mode** so Flutter plugins can use symlinks (`start ms-settings:developers`).

## Structure

```
lib/
  main.dart
  app/                 # MaterialApp + routes
  core/
    theme/             # palettes, ThemeData, ThemeController
    constants/         # spacing + radii
  data/
    models/            # Book, School
    mock/              # sample content
  features/
    auth/presentation/ # LoginPage
    home/presentation/ # HomeShell + HomePage
  shared/widgets/      # glass, buttons, chips, banners, nav
```

## Screens

- **Login** — logo hero, glass auth card, theme dots (Forest / Ocean / Sunset / Midnight), email/password, Sign in → Home
- **Home** — header, search, school carousel, category chips, popular books, floating glass bottom nav
# elibra-flutter-mobile-startup
