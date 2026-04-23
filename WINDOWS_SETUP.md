# Windows Quick Start Guide: ReceiptScan

This guide covers getting the Python FastAPI backend and Flutter frontend running perfectly on Windows.

## 1. Prerequisites

Ensure your system has the following installed:
*   **Git**
*   **Python (3.10+)**: Check "Add Python to PATH" during install.
*   **PostgreSQL (14+)**: Remember your superuser password.
*   **Tesseract OCR Engine**: Add installation folder (e.g. `C:\Program Files\Tesseract-OCR`) to your System `PATH`.

## 2. Download the Repository

```powershell
git clone https://github.com/FirmS26/ReceiptScan.git
cd ReceiptScan
```

## 3. Database & Backend Setup

First, create the empty PostgreSQL database using the default installation path:

```powershell
& "C:\Program Files\PostgreSQL\18\bin\createdb.exe" -U postgres receipt_scan_dev
```

Next, enter the backend, create your Python virtual environment, and run the automated startup script:

```powershell
cd backend
python -m venv .venv
.\run_backend.bat
```

*Note: The script will prompt for your PostgreSQL password. It automatically installs dependencies, migrates your database tables, and launches the server.*

**Verify it Works:** Open [http://localhost:8000/docs](http://localhost:8000/docs) in your browser to see the interactive backend API.

## 4. Frontend Setup (Flutter)

If you don't have Flutter installed, run these PowerShell commands to download it and configure your path automatically:

```powershell
New-Item -ItemType Directory -Force -Path "C:\src"
git clone https://github.com/flutter/flutter.git -b stable C:\src\flutter
[Environment]::SetEnvironmentVariable("Path", [Environment]::GetEnvironmentVariable("Path", "User") + ";C:\src\flutter\bin", "User")
$env:PATH += ";C:\src\flutter\bin"
```

Finally, navigate to the frontend folder and launch the desktop app:

```powershell
cd frontend
flutter pub get
flutter run -d windows
```

> [!WARNING]  
> **Symlink Error (`Building with plugins requires symlink support`):** Windows blocks standard users from creating symlinks. To fix permanently, search for **"Developer Mode"** in Windows Settings (or run `start ms-settings:developers`) and turn the toggle **ON**.

## 5. Android Emulator Setup

To test the Flutter frontend on a virtual Android device, you need the Android SDK Command-line Tools installed:

1. Open **Android Studio** and go to **Tools > SDK Manager** (or click "More Actions" on the welcome screen).
2. Go to the **SDK Tools** tab, check **Android SDK Command-line Tools (latest)**, and apply the install.
3. Accept the Android SDK licenses by running:
    ```powershell
    flutter doctor --android-licenses
    ```
    *(Press `y` to accept each prompt).*

    > [!WARNING]
    > **Error: `Android sdkmanager not found`**: If you get this error when running the command above, it means you skipped the previous steps. You **MUST** install the "Android SDK Command-line Tools" inside Android Studio's SDK Manager first.

4. Create an emulator via Android Studio (Recommended):
    - In Android Studio, go to **Tools > Device Manager**.
    - Click **Create Device** (or the **+** icon).
    - Choose a phone hardware profile (like Pixel 7) and click Next.
    - Click the **Download** button next to a system image (like **API 34** or latest). This prevents the "No suitable Android AVD system images" error.
    - Click Next and Finish. You can launch it by clicking the Play (▷) button!
    - *(Alternatively, you can create one via terminal if images are downloaded beforehand: `flutter emulators --create`)*

5. Once the emulator is visually running on your screen, start your app:
    ```powershell
    cd frontend
    flutter run
    ```
    Select your running Android Emulator from the list of devices when prompted.