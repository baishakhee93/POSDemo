# BaishakheeMarket

BaishakheeMarket is a high-performance, responsive multi-portal Flutter application supporting **Android, Windows, and Web**. It provides a unified marketplace and Point of Sale (POS) ecosystem tailored for customers, vendors, and Super Admins.

---

## 🌟 Core Features & Portals

### 1. Customer Portal (`CustomerDashboardScreen`)
- **Storefront & Catalog**: Displays grocery essentials, dairy, tea, beverages, atta & rice, and oils with dynamic search and instant filtering.
- **Dynamic & API Category Filtering**: Automatically fetches and displays all categories from backend APIs (`StorefrontService` / `CategoryService`) and local catalog products. Supports case-insensitive filtering by category name and category ID (`categoryId`).
- **Live Sync & Refresh**: Features dedicated sync/refresh buttons in the app bar and catalog header with snackbar feedback to pull the latest catalog and category updates from the API.
- **Product Display Cards**: Modern UI cards featuring Bestseller pill badges, favorite heart toggles, star ratings (`4.8`), unit/prep time info (`250 ml · 5 min`), formatted prices (`₹3.80`), and quick `+ Add` actions.
- **Product Details Screen**: Fully responsive design supporting desktop two-column layouts and mobile views. Includes hero image previews, size selector cards (`250 ml`, `350 ml`, `450 ml`), sugar preference chips (`None`, `Less`, `Regular`), custom note inputs, and quantity steppers.
- **Cart & Checkout UI**: Comprehensive cart screen featuring item thumbnails, edit/remove actions, quantity steppers, pickup vs. delivery toggle, coupon application, subtotal breakdown, free shipping indicators, and secure checkout.
- **Order History UI**: Status-tabbed order management (`All orders`, `In progress`, `Completed`, `Cancelled`), search by order ID, date range filter (`Last 30 days`), status badges (`Preparing`, `Completed`, `Cancelled`), item thumbnails, and pagination footer (`Showing 1–3 of 12 orders`).
- **My Account UI**: Sidebar navigation (`Overview`, `Order history`, `Favourites`, `Saved addresses`, `Payment methods`, `Settings`), profile initials avatar (`AS`), personal details editor, coffee rewards loyalty tracker with progress bar (`80 points`), default saved address manager, and recent order quick view.

### 2. Vendor Portal (`VendorDashboardHub`)
- **Store Setup & Management**: Configure store profile, categories, logos, and operational status.
- **Product & Inventory Control**: Add/update products, manage stock levels, barcodes, pricing, and image attachments.
- **Order Processing & Fulfillment**: Accept incoming orders, update fulfillment statuses (`PLACED`, `PACKED`, `SHIPPED`, `COMPLETED`), and track vendor payouts.

### 3. Super Admin Portal (`SuperAdminScreen`)
- **Dashboard Metrics**: Real-time sales summaries, order volume, and system health.
- **Approval Queues**: Review pending vendor and customer registration requests with approve/reject workflows and detailed audit notes.
- **Audit Logs**: Comprehensive tracking of all system events and actor activities.

### 4. POS Register (`RegisterScreen`)
- **Physical Register POS**: Barcode scanning/lookup, quick cart building, tax calculations (1.8% Demo GST), cash/UPI payment recording, and receipt generation.
- **Offline & Local Persistence**: SQLite database support for mobile/desktop and SharedPreferences/LocalStorage for web.

---

## 🏗️ Architecture & Project Structure

- `lib/database/database_helper.dart`: Dedicated database and local persistence manager (Sqflite for mobile/desktop, SharedPreferences/LocalStorage for web, catalog seeding, orders storage).
- `lib/api/`: REST API client and 35+ specialized service modules (`StorefrontService`, `CategoryService`, `ProductService`, `SalesService`, `AccountService`, `AdminService`, etc.).
- `lib/views/`: Screen implementations for customer dashboard, shop, product details, cart, order history, tracking, vendor hub, store setup, super admin, and POS register.
- `lib/market_theme.dart`: Centralized Material 3 market color palette and typography.

---

## 🚀 Getting Started & Run Instructions

### Prerequisites
- Flutter SDK (version 3.44.4 or compatible stable release)
- Dart SDK (version 3.12.2 or newer)

### Installation & Execution
```sh
# Install dependencies
flutter pub get

# Run static analysis
flutter analyze

# Run unit and widget tests
flutter test

# Run on Web (Chrome)
flutter run -d chrome

# Run on Windows Desktop (requires Visual Studio Desktop C++ workload)
flutter run -d windows

# Run on Connected Android Device or Emulator
flutter devices
flutter run -d <android-device-id>
```

### Building for Production
- **Web**: `flutter build web`
- **Windows**: `flutter build windows`
- **Android APK**: `flutter build apk` (requires Android SDK 36 and Java 17).

---

## 🔌 Connecting to a Backend REST API

To connect the app to a live backend REST server, pass the `POS_API_URL` compile-time environment variable:

```sh
flutter run -d chrome --dart-define=POS_API_URL=https://your-api.example/api/v1
```

- **Web & Windows Default**: `http://localhost:8080/api/v1`
- **Android Emulator Default**: `http://10.0.2.2:8080/api/v1`
- **Live Auth**: Supply `--dart-define=MARKET_LIVE_AUTH=true` along with `--dart-define=POS_API_URL=...` to enable server authentication.

See [API-STATUS.md](API-STATUS.md) for backend route mappings, expected schemas, and integration guidelines.
