# Inventory Scanner (FL-012)

A Flutter mobile app that helps a small shop manage products and stock by
scanning QR codes or entering product details manually. All data is stored
locally on the device in a SQLite database. No internet connection, backend or
API is used, and all sample business data is fictional.

## Features

- **Dashboard:** total products, total stock quantity, low-stock count,
  quick access to the scanner, and recent inventory activity.
- **QR scanner:** uses the phone camera to read product QR codes, looks the
  product up in the local database, and opens its details. Invalid and unknown
  codes are handled, camera permission denial is handled, and a manual product
  ID entry option is always available.
- **Product management:** add, edit and delete (with confirmation) products;
  search by name or product ID; filter by category or low stock; duplicate
  product IDs are rejected.
- **Stock management:** increase or decrease stock, negative stock is never
  allowed, the new quantity is shown immediately, low-stock warnings are
  displayed, and every change is saved in a stock history.
- **Local database:** products and stock history are saved in SQLite and remain
  after the app is closed and reopened.

## Tech stack

| Part | Technology |
|---|---|
| Framework | Flutter (Dart), Material Design 3 |
| Local database | `sqflite` (SQLite) |
| QR scanning | `mobile_scanner` |
| Other packages | `path`, `intl` |
| Platform | Android (minimum SDK 24) |

## Project structure

```
lib/
  main.dart
  models/
    product.dart
    stock_transaction.dart
  database/
    database_helper.dart
  services/
    inventory_service.dart
    scanner_service.dart
  screens/
    splash_screen.dart
    main_shell.dart
    dashboard_screen.dart
    inventory_list_screen.dart
    scanner_screen.dart
    add_edit_product_screen.dart
    product_details_screen.dart
    stock_update_screen.dart
    settings_screen.dart
  widgets/
    stat_card.dart
    product_card.dart
    empty_state.dart
  utils/
    app_theme.dart
    helpers.dart
test/
  scanner_service_test.dart
```

## Getting started

### Requirements

- Flutter SDK (stable channel) and VS Code with the Flutter extension
- Android Studio / Android SDK, with `flutter doctor` showing the Android
  toolchain as OK
- An Android phone with USB debugging turned on (recommended, because the
  scanner needs a real camera)

### Run the app

```bash
git clone <your-repository-url>
cd inventory_scanner
flutter pub get
flutter devices
flutter run -d <your-device-id>
```

The first build can take a few minutes.

### Run the automated tests

```bash
flutter test
```

## Supported QR code contents

The app reads these formats from a QR code:

| Format | Example |
|---|---|
| Plain product ID | `P-1001` |
| Prefixed product ID | `INV:P-1001` or `PRODUCT:P-1001` |
| JSON | `{"productId":"P-1001"}` |

Web links, empty codes, broken JSON, IDs longer than 50 characters, and IDs
with special characters are rejected with a message.

## Limitations

- Android only (iOS is not configured).
- Data is stored on one device only, with no cloud sync or backup.
- Single user, no login.
- A product ID cannot be changed after the product is created.

## Possible future enhancements

- Barcode formats (EAN, UPC, Code 128) and QR code generation for new products
- Export inventory and history as CSV
- Cloud backup and multi-device sync
- Charts and reports
- Dark theme

## Screenshots

All screenshots were taken on a real device (OPPO CPH2333, Android 13).

| Screen | File |
|--------|------|
| Negative stock blocked | `screenshots/01_negative_stock_blocked.png` |
| Search results ("pen") | `screenshots/03_search_pen.png` |
| Search with no result | `screenshots/03b_search_no_result.png` |
| Scan valid QR (P-1001) | `screenshots/04_scan_valid_P1001.png` |
| Scan unknown QR (P-9999) | `screenshots/05_scan_unknown_P9999.png` |
| Scan invalid QR | `screenshots/06_scan_invalid_chars.png` |
| Scan web link QR | `screenshots/06b_scan_web_link.png` |
| Manual entry | `screenshots/07_manual_entry.png` |
| Manual entry dialog | `screenshots/07a_manual_entry_dialog.png` |
| Manual entry invalid ID | `screenshots/07b_manual_invalid.png` |
| Camera permission request | `screenshots/08a_permission_request.jpg` |
| Edit product | `screenshots/09_edit_product.png` |
| Delete confirmation | `screenshots/10a_delete_confirm.png` |
| Product deleted | `screenshots/10b_delete_done.jpg` |
| Dashboard recent activity | `screenshots/11_dashboard_activity.png` |