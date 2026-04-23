@echo off

cd /d "%~dp0"

echo ==============================
echo Starting Backend (Windows Fix)
echo ==============================

REM 1. Ensure venv exists
if not exist ".venv" (
    echo Creating virtual environment...
    python -m venv .venv
)

REM 2. Activate venv
echo Activating virtual environment...
call .venv\Scripts\activate

REM 3. Install dependencies
if exist requirements.txt (
    echo Installing dependencies...
    python -m pip install -r requirements.txt
) else (
    echo ERROR: requirements.txt not found!
    pause
    exit /b
)

REM 4. Set DB config
set DB_USER=postgres
set DB_HOST=localhost
set DB_PORT=5432
set DB_NAME=receipt_scan_dev
set DATABASE_URL=postgresql+asyncpg://%DB_USER%@%DB_HOST%:%DB_PORT%/%DB_NAME%

REM 5. Run migrations (safe way)
echo Running Alembic migrations...
python -m alembic -c api/adapters/alembic.ini upgrade head

REM 6. Start server
echo Starting FastAPI server...
set PYTHONPATH=.
python -m uvicorn main:app --host 0.0.0.0 --port 8000 --reload

pause