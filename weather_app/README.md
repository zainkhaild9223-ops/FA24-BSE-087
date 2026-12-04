# SkyCast v2

Flutter weather app using Open-Meteo (free, no API key).

Needs Flutter 3.27 or newer.

## What is new in v2

- **GPS location** — tap the target icon in the header. The app asks for
  location permission once, finds your city and loads its weather.
- **Air quality** — US AQI, category (Good / Moderate / Unhealthy...),
  PM2.5, PM10, ozone and NO2, from the Open-Meteo Air Quality API.
- **UV index** — current UV with level (Low / Moderate / High / Very high /
  Extreme) and today's highest UV, in the details grid.
- **Favourite cities** — tap the heart in the header to save the current
  city. Favourites show at the top of the search screen; tap one to open
  it, tap the X to remove it.
- **Offline data** — every good load is saved on the phone. If the internet
  is off, the app shows the last saved weather with an "Offline" banner
  instead of an error screen.
- **Auto-refresh** — weather refreshes by itself every 15 minutes, and the
  "Updated ..." line under the forecast shows the last refresh time.
  Pull down to refresh any time.
- **SQLite storage** — favourites, last city, unit and offline cache are
  now saved in SQLite (sqflite, file skycast.db, two tables: favourites
  and settings). No SharedPreferences anymore. Two screens only: Home
  and Search.

## What is new in v1.3 (premium + fixes)

- **Premium UI** — deeper three-stop gradients for every weather type,
  glass header buttons, SKYCAST wordmark, soft shadows on cards and the
  big temperature, letter-spaced section titles, dividers in the 7-day
  list, premium dark search screen with a rounded search field.
- **Wind direction** — the Wind tile now shows the compass direction
  too, e.g. "12 km/h NW".
- **Air quality is optional now** — if the air API fails, the weather
  still shows without the air card. Before, one failed call hid the
  whole screen.
- **Fixes** — empty forecast data can no longer crash the home screen;
  silent auto-refresh no longer pops a snack bar every 15 minutes;
  GPS gets a 15-second limit instead of spinning forever; search no
  longer flashes a loading bar for an old query; dead code removed.
- **Faster loading (v1.3.2)** — forecast and air quality now load
  together at the same time instead of one after the other, so the
  wait is about half on a slow connection. Storage never crashes the
  app either: on web it just returns defaults.

## Run

In this folder:

    flutter create . --project-name skycast
    flutter pub get
    flutter run

`flutter create .` adds the android/ios/web folders and keeps the code in
lib/. If it adds test/widget_test.dart, delete that file (it tests the
default counter app).

SQLite (sqflite) works on Android and iOS, not on web. On web the app
still works, but favourites and offline cache are not saved — storage
just returns the defaults instead of crashing. For the full app (with
SQLite saving), run on an Android emulator or phone (`flutter run`),
not on Chrome.

## Permissions

### Internet (needed for release builds)
Android, in android/app/src/main/AndroidManifest.xml, above `<application>`:

    <uses-permission android:name="android.permission.INTERNET"/>

macOS only: add to both files in macos/Runner/*.entitlements:

    <key>com.apple.security.network.client</key><true/>

### Location (needed for the GPS button)
Android, in the same AndroidManifest.xml:

    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>

iOS, in ios/Runner/Info.plist, inside `<dict>`:

    <key>NSLocationWhenInUseUsageDescription</key>
    <string>SkyCast uses your location to show weather for where you are.</string>

Without these, the GPS button shows a permission message instead of
crashing. The rest of the app works without location.

## Build an APK

    flutter build apk --release

## APIs used (all free, no key)

- Forecast: api.open-meteo.com/v1/forecast — current, hourly and 7-day
  weather, including UV index.
- Air quality: air-quality-api.open-meteo.com/v1/air-quality — US AQI,
  PM2.5, PM10, ozone, NO2.
- City search: geocoding-api.open-meteo.com/v1/search.
- GPS reverse geocoding: api.bigdatacloud.net/data/reverse-geocode-client
  (free, no key) — turns GPS coordinates into a city name. Plain HTTP,
  so it works on Android, iOS and web with no extra plugin.

## Licence note

Open-Meteo's free tier is for non-commercial use (up to 10,000 calls a day)
and requires attribution, which the app shows at the bottom.

## Files

- lib/main.dart — app entry, dark theme.
- lib/home_screen.dart — home screen: loading, offline cache, auto-refresh,
  GPS button, favourites button, last-updated line.
- lib/search_screen.dart — city search + favourites list.
- lib/weather_service.dart — all Open-Meteo calls.
- lib/location_service.dart — GPS permission + current city (BigDataCloud
  reverse-geocode over HTTP, works on web too).
- lib/storage.dart — SQLite storage (sqflite): saved city, unit,
  favourites, offline cache.
- lib/models.dart — City, Weather, AirQuality and forecast models.
- lib/weather_style.dart — weather code to label, icon and background.
- lib/widgets.dart — current, hourly, daily, air quality and details cards.
<img width="1043" height="657" alt="1 mad" src="https://github.com/user-attachments/assets/a7080420-20ad-4d13-a960-7f09a6de1289" />
<img width="1027" height="649" alt="mad 2" src="https://github.com/user-attachments/assets/661b0aaf-7bfc-466f-b21a-e63bdc8560ec" />
<img width="1047" height="648" alt="mad 3" src="https://github.com/user-attachments/assets/cd1bdf64-b335-45c7-8fb3-ac2a31a0ec2c" />


