# Receipt Scanner Backend

This is the FastAPI backend for the Receipt Scanner application. It handles image upload, OCR processing using Tesseract, and data persistence.

## Prerequisites

- **Python 3.10+**
- **Tesseract OCR Engine**
- **PostgreSQL 14+**

### Tesseract Installation
You must have Tesseract installed on your system for the OCR features to work.
**macOS (Homebrew):**
```bash
brew install tesseract
brew install tesseract-lang
```
**Windows:**
Download the installer from [UB-Mannheim/tesseract](https://github.com/UB-Mannheim/tesseract/wiki).
# 1. Change to the backend directory
cd backend
# 2. If you haven't created a virtual environment yet, run this once:
python -m venv .venv

# 3. Activate Virtual Environment and install requirements:
.\.venv\Scripts\activate
pip install -r requirements.txt
# 4. Run database migrations and start the server:
python -m alembic -c api/adapters/alembic.ini upgrade head
python -m uvicorn main:app --reload


### 🚀 Quick Start Guide

Follow these steps in order to install dependencies, create the database, and run the backend locally.

**1. Create and activate your virtual environment:**
```bash
python -m venv .venv
source .venv/bin/activate  # On Windows: .venv\Scripts\activate
```

**2. Install dependencies:**
```bash
pip install -r requirements.txt
```

**3. Setup the PostgreSQL Database:**
*(Make sure PostgreSQL is installed and running on your Mac/PC)*
```bash
make db-create
make db-upgrade
```

**4. Run the FastAPI Server:**
```bash
make run-dev
```
The API will be available at `http://localhost:8000`.
Swagger UI Documentation is available at `http://localhost:8000/docs`.

---

## 🪟 A Note for Windows Developers

The `Makefile` has been updated to be cross-platform, but you still need a few things set up to use it efficiently in **PowerShell**.

### 1. Install Make
If you use Chocolatey (Recommended - sets PATH automatically):
```powershell
choco install make
```

If you use Winget:
```powershell
winget install GnuWin32.Make
```
***CRITICAL STEP FOR WINGET**: The `winget` installer does **not** add Make to your Windows PATH automatically! You must press the Windows Key, type "Environment Variables", click "Edit the system environment variables", double-click the `Path` variable, and add this new line:
`C:\Program Files (x86)\GnuWin32\bin`

*Restart your terminal (and VS Code) completely after installing.*

### 2. Virtual Environment
When creating your virtual environment, use the standard command:
```powershell
python -m venv .venv
```
The `Makefile` is smart enough to find the python executable in `.venv\Scripts\` automatically. You **do not** need to activate the environment to use `make` commands.

### 3. Environment Variables (Optional)
By default, the `Makefile` will attempt to connect to a local PostgreSQL database named `receipt_scan_dev` using your current system username. **If your setup matches these defaults, you don't need to do anything else!**

However, if you need to override these (e.g., a different database name or user), you must set them in your PowerShell session before running `make`:
```powershell
$env:DB_USER = "your_user"
$env:DB_NAME = "your_db"
make run-dev
```
*(Note: Unlike macOS/Linux, PowerShell requires these to be set on separate lines before the `make` command.)*

### 4. Alternative: WSL (Recommended)
For the best development experience that matches the production environment, we highly recommend using **WSL (Windows Subsystem for Linux)**. If you use WSL, you can use `make` exactly as you would on a Mac without any extra configuration.

---

## 🛠️ Database Migrations

### Standard Migrations using Alembic
The official way to handle database schema changes is to use Alembic:
1. Update your SQLAlchemy models in `core/domain/models.py` or your Table definitions in `api/adapters/orm.py`.
2. Generate a migration script: `make db-rev MSG="Add new feature"` (or `.venv\Scripts\alembic revision --autogenerate -m "Msg"` on Windows).
3. Apply the migration: `make db-upgrade` (or `.venv\Scripts\alembic upgrade head`).

### Temporary/Manual Migrations (`tmp_migrate.py`)
Sometimes, automatic Alembic revision generation might fail due to database driver mismatches on local setups (especially around `asyncpg` bindings). We have a `tmp_migrate.py` script to instantly execute raw SQL `ALTER TABLE` commands safely.

**How to run a manual migration:**
1. Open `tmp_migrate.py`
2. Update the raw SQL query string inside the `conn.execute(text("..."))` block to execute your schema changes.
3. Simply execute it via the Python interpreter in your virtual environment:
   ```bash
   .venv\Scripts\python tmp_migrate.py
   ```
   *Note: This script has been updated to automatically prompt for your PostgreSQL password exactly like `run_backend.bat`.*
