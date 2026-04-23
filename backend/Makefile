.PHONY: install run fmt lint check clean db-create db-upgrade db-downgrade db-rev

PY := python3

# Environment Defaults
PYTHONPATH_DEV := .
DB_USER ?= $$(whoami)
DB_HOST ?= localhost
DB_PORT ?= 5432
DB_NAME ?= receipt_scan_dev
DATABASE_URL ?= postgresql+psycopg2://$(DB_USER)@$(DB_HOST):$(DB_PORT)/$(DB_NAME)
ASYNC_DATABASE_URL ?= postgresql+asyncpg://$(DB_USER)@$(DB_HOST):$(DB_PORT)/$(DB_NAME)

install:
	$(PY) -m pip install -r requirements.txt

run:
	PYTHONPATH=$(PYTHONPATH_DEV) \
		DATABASE_URL="$(ASYNC_DATABASE_URL)" \
		$(PY) -m uvicorn main:app --reload

fmt:
	$(PY) -m black .

lint:
	$(PY) -m ruff check --fix .
	$(PY) -m black .

check:
	$(PY) -m ruff check .
	$(PY) -m mypy .

clean:
	rm -rf __pycache__ .pytest_cache .ruff_cache .mypy_cache build dist *.egg-info

db-create:
	@echo "Creating PostgreSQL database: $(DB_NAME)"
	createdb $(DB_NAME) || echo "Database may already exist."

db-upgrade:
	DATABASE_URL="$(DATABASE_URL)" \
		PYTHONPATH=$(PYTHONPATH_DEV) $(PY) -m alembic -c api/adapters/alembic.ini upgrade head

db-downgrade:
	DATABASE_URL="$(DATABASE_URL)" \
		PYTHONPATH=$(PYTHONPATH_DEV) $(PY) -m alembic -c api/adapters/alembic.ini downgrade -1

db-rev:
	@if [ -z "$(MSG)" ]; then \
		echo "Error: MSG is not set. Usage: make db-rev MSG=\"your message\""; \
		exit 1; \
	fi
	@echo "Creating new Alembic revision..."
	DATABASE_URL="$(DATABASE_URL)" \
		PYTHONPATH=$(PYTHONPATH_DEV) $(PY) -m alembic -c api/adapters/alembic.ini revision --autogenerate -m "$(MSG)"
