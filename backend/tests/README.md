# Testing Directory

The `tests` directory contains the automated test suites for the application, designed to verify the correct behavior of the Hexagonal Architecture's various components.

Currently, it focuses heavily on **Integration Tests**. These tests validate two critical boundaries of our application:
1. **Driven Adapters (Repositories)**: Verifying that our SQLAlchemy repository implementations correctly interact with the database.
2. **Driving Adapters (Web API)**: Verifying that our FastAPI HTTP endpoints correctly route requests, serialize structured domain data, and orchestrate underlying services.

The tests are executed using `pytest` and `pytest-asyncio` for handling asynchronous operations.

## Directory Structure

```text
tests/
├── README.md                           # This documentation file
├── __init__.py
├── conftest.py                         # Global pytest fixtures and DB setup/teardown
└── integration/
    ├── __init__.py
    ├── api/                            # HTTP Route Integration Tests (Driving Adapters)
    │   ├── test_auth_routes.py         # Tests /auth endpoints (register, login, me)
    │   ├── test_basket_routes.py       # Tests /basket endpoints (status, period updates)
    │   ├── test_budget_routes.py       # Tests /budgets endpoints (limits, history)
    │   ├── test_item_routes.py         # Tests /items endpoints (CRUD, comparison)
    │   └── test_receipt_routes.py      # Tests /receipts endpoints (upload, status, deletion)
    ├── test_budget_repository.py       # DB tests for budget operations
    ├── test_inflation_basket_repository.py # DB tests for inflation basket queries
    ├── test_receipt_repository.py      # DB tests for receipt and item cascades
    └── test_user_repository.py         # DB tests for user management
```

### Files and Subdirectories

- **`conftest.py`**: A special `pytest` file containing global test fixtures. This file is responsible for setting up the test environment:
  - **In-Memory SQLite**: It provisions a lightweight, ephemeral `aiosqlite` database to execute integration tests without requiring an external PostgreSQL instance.
  - **Dependency Overrides**: It overrides FastAPI's `Depends(get_db)` to yield the test database session, preventing the app from accidentally hitting production data.
  - **`AsyncClient` Fixture**: It provides an `httpx.AsyncClient` that allows us to send mock HTTP requests directly to the FastAPI `app` object.

### `integration/`
This root subdirectory contains the **Repository Integration Tests**. These tests verify the Driven Adapters (e.g., `api/adapters/repositories/`). They directly instantiate repository classes with the test database session, bypassing the web layer entirely to ensure that SQLAlchemy queries translate correctly to our domain models.

### `integration/api/`
This subdirectory contains the **HTTP Route Integration Tests**. These tests verify the Driving Adapters (`api/routes/`). They act as "black box" end-to-end integration tests that send JSON payloads to our endpoints (using the `async_client`) and assert on the returned HTTP status codes and JSON schemas. These tests implicitly validate the routing, DTO serialization, domain service logic, and the backend database all in one swoop.

---

## Suggestions for Future MVP Improvements (Hexagonal Architecture)

1. **Mock Ports for Fast Unit Tests**: While the current integration tests are comprehensive, they are "slow" because they hit a real SQLite database. To adhere strictly to Hexagonal Architecture, we should introduce a `tests/unit/core/` directory. By creating in-memory mock implementations of our Ports (e.g., `class MockUserRepository(UserRepository): ...`), we can test the complex business logic residing in `core/services/` in milliseconds, entirely decoupled from FastAPI or SQLAlchemy.
2. **Expand Web Adapter Failure States**: The current `api/` tests primarily focus on the "Happy Path" (valid uploads, successful logins, etc.). Prioritize adding tests that force edge-case failures (e.g., uploading invalid files, fetching receipts belonging to *other* `userIDs`, negative budgets) to ensure the REST layer maps core exceptions to 400/403/404 HTTP codes securely.
3. **Dedicated Test Database Configuration**: While `aiosqlite` is currently sufficient, the production app relies on `Asyncpg` and PostgreSQL. Since SQLite handles datatypes like `Date` and `Decimal` differently, we should leverage Pydantic Settings to allow passing a genuine local Postgres connection string (perhaps via `testcontainers-python` or Docker Compose) to the test suite to guarantee 1:1 database behavioral parity for the MVP phase.
