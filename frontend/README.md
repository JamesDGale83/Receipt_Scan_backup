# ReceiptScan: Mobile Frontend (Flutter)

The **ReceiptScan** frontend is a high-performance mobile application built with Flutter. It focuses on a premium, tactile user experience with a "Forest Green & Ivory" aesthetic, providing users with a comprehensive dashboard for tracking personal inflation, managing budgets, and processing scanned receipts.

## 🎨 Design System: "Nature & Precision"

The application uses a custom-curated color palette and typography system defined in `lib/theme/app_colors.dart`:
- **Forest Green (#2D4F1E)**: Used for primary actions, branding, and status indicators.
- **Ivory/Background (#FDF8F1)**: Used as the primary canvas for a warm, soft-on-the-eyes experience.
- **Micro-Animations**: Uses smooth transitions (e.g., Circle-to-Square button transitions) and gesture-based navigation.

## 📁 Directory Structure

```text
lib/
├── core/
│   ├── api_client.dart      # Singleton Dio instance with base URL for backend communication
│   └── auth_service.dart    # Token lifecycle management and user authentication logic
├── screens/                  # Feature-rich UI pages
│   ├── home_page.dart        # Main dashboard with aggregate inflation and spending trends
│   ├── log_in.dart           # User entry point with secure credential handling
│   ├── inflation_basket_page.dart # Detailed personal inflation analysis (summary & items table)
│   ├── edit_basket.dart      # Modal-driven period selection with receipt history context
│   ├── budget_page.dart      # Real-time spending vs. limit tracking
│   ├── all_receipts_page.dart # Scrollable history of all scanned assets
│   └── view_receipt.dart     # Detailed breakdown of individual OCR extractions
├── services/                 # Lean API adapters (Business Logic Proxies)
│   ├── analytics_service.dart # Bridges dashboard insights from the backend
│   ├── basket_service.dart    # Manages inflation basket syncing and period updates
│   ├── budget_service.dart    # Fetches active budgets and updates limits
│   └── receipt_service.dart   # Handles image uploads and extraction status checks
└── theme/
    └── app_colors.dart       # Centralized design tokens (Colors, Typography)
```

## 🚀 Key Features

### 1. Personal Inflation Tracker
- **Dynamic Periods**: Set custom analysis windows (e.g., 2022 to 2024).
- **History Context**: The `EditBasketPage` fetches your actual receipt dates so you can pick data-rich periods for analysis.
- **Aggregate Summary**: A high-level card showing your personal price change % compared to national averages.

### 2. OCR Scanning Pipeline
- **Real-time Status**: Displays "PENDING" or "SUCCESS" as the backend background worker processes images.
- **Itemized Extraction**: Automatically breaks down store names, dates, and individual item costs.

### 3. Budget Monitoring
- **Visual Gaugability**: Shows a progress bar of current spending vs. monthly limits.
- **Multi-Period Sync**: Budgets automatically sync with your most recent receipt data.

## 🛠️ Tech Stack & Dependencies

- **Framework**: Flutter (Dart)
- **HTTP Client**: `Dio` (with interceptors for JWT Bearer Tokens)
- **Date Utilities**: `intl` (Parsing and formatting for global receipt consistency)
- **Image Handling**: `image_picker` (Standardized camera/gallery access)

---

## 🏃 Running the App

1. Ensure the backend is running (default: `localhost:8000`).
2. Update `lib/core/api_client.dart` with your local IP if running on a physical device.
3. Run `flutter pub get`.
4. Run `flutter run`.

> **Note for Windows Developers:** If you just installed Flutter via PowerShell and receive a *"'flutter' is not recognized"* error, your current terminal session hasn't refreshed its system variables yet. Either restart your terminal or quickly refresh it by running:
> `$env:PATH += ";C:\src\flutter\bin"`

> [!WARNING]  
> **Symlink Error (`Building with plugins requires symlink support`):** Windows blocks standard users from creating symlinks. To fix this permanently, open your start menu, search for **"Developer Mode"** (or run `start ms-settings:developers` in your terminal), and turn the toggle **ON**. (Alternatively, open a new terminal using "Run as Administrator").
