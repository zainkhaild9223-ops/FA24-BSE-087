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

<img width="747" height="1600" alt="mad mobile (2)" src="https://github.com/user-attachments/assets/5ac49044-98c5-41dd-85c7-a7fe397bfffa" />
<img width="758" height="1600" alt="mad mobile (1)" src="https://github.com/user-attachments/assets/77eb302d-436f-4f9d-ae12-34b566cf2334" />

<img width="1043" height="657" alt="1 mad" src="https://github.com/user-attachments/assets/a7080420-20ad-4d13-a960-7f09a6de1289" />
<img width="1027" height="649" alt="mad 2" src="https://github.com/user-attachments/assets/661b0aaf-7bfc-466f-b21a-e63bdc8560ec" />
<img width="1047" height="648" alt="mad 3" src="https://github.com/user-attachments/assets/cd1bdf64-b335-45c7-8fb3-ac2a31a0ec2c" />


