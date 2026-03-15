# CashGuard (Flutter Offline Money Manager)

CashGuard is a Flutter mobile app for managing personal finances **offline-first**. It’s designed with a modern fintech UI and stores data locally using **SQLite** so it can work without an internet connection.

## Project goal

Build a simple, reliable money manager that lets you:

- **Track transactions** (income/expense) with category, note, and date.
- **Review history** with filtering and quick summaries.
- **See reports** (period summaries + category breakdowns).
- **Customize settings** (app preferences and utilities).

## Screens

- **Dashboard**: balance overview, quick stats, recent transactions.
- **Add Transaction**: form to add income/expense entries.
- **Transaction History**: grouped list with filters and swipe-to-delete.
- **Reports**: period selector, summary cards, charts, top categories.
- **Settings**: preferences and app actions.

## Tech stack

- **Flutter** (Material)
- **SQLite** via `sqflite`
- Local file access via `path_provider` and `path`

## Getting started

### Prerequisites

- Flutter SDK installed
- Android SDK installed (for Android builds)

### Install dependencies

```bash
flutter pub get
```

### Run on an emulator

```bash
flutter emulators
flutter emulators --launch <emulator_id>
flutter run
```

### Run on a physical Android phone (USB)

1. Enable **Developer options** → turn on **USB debugging**.
2. Connect the phone via USB and set USB mode to **File transfer (MTP)**.
3. Confirm the prompt **Allow USB debugging** on the phone.
4. Verify connection:

```bash
adb devices
flutter devices
```

5. Run:

```bash
flutter run
```

If `adb` is not found, ensure Android SDK `platform-tools` is installed and `adb` is on your PATH (or run it via its full path).

## Project structure

```text
lib/
  app/
    theme/
  features/
    dashboard/
    add_transaction/
    transaction_history/
    reports/
    settings/
  data/
test/
```

## Notes

- The app is intended to work offline; internet access is only needed for development (fetching packages / Gradle dependencies).
