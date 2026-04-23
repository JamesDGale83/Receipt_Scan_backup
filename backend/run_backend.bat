@echo off
REM ==============================
REM Receipt Scanner Backend Launcher
REM ==============================

REM 1️⃣ Navigate to backend folder
cd /d "%~dp0"

REM 2️⃣ Activate Python virtual environment
echo Activating virtual environment...
call .venv\Scripts\activate

REM 3️⃣ Install Python dependencies (optional if already installed)
echo Installing Python dependencies...
pip install -r requirements.txt

REM 4️⃣ Set database variables
set DB_USER=postgres
set DB_HOST=localhost
set DB_PORT=5432
set DB_NAME=receipt_scan_dev

REM Prompt for password to prevent auth failures on fresh clones
set /p DB_PASSWORD="Enter PostgreSQL Password for %DB_USER% (leave blank if none): "
if "%DB_PASSWORD%"=="" (
    set DATABASE_URL=postgresql+asyncpg://%DB_USER%@%DB_HOST%:%DB_PORT%/%DB_NAME%
) else (
    set DATABASE_URL=postgresql+asyncpg://%DB_USER%:%DB_PASSWORD%@%DB_HOST%:%DB_PORT%/%DB_NAME%
)

REM 5️⃣ Create PostgreSQL database (ignore error if it exists)
echo Creating database %DB_NAME%...
createdb %DB_NAME% 2>nul || echo Database may already exist.

REM 6️⃣ Run Alembic migrations
echo Running Alembic migrations...
.venv\Scripts\alembic -c api/adapters/alembic.ini upgrade head

REM 7️⃣ Start FastAPI server
echo Starting FastAPI server...
set PYTHONPATH=.
python -m uvicorn main:app --reload

pause