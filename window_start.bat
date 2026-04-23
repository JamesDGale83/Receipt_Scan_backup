cd backend
.venv\Scripts\activate

python -m alembic -c api/adapters/alembic.ini upgrade head
python -m uvicorn main:app --reload