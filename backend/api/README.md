# API Adapters Layer

The `api` directory serves as the **outer layer** of our Hexagonal Architecture. It is responsible for bridging the pure business logic in `core/` to the outside world, namely the HTTP web interface, the optical character recognition engine (Tesseract), and the PostgreSQL database.

Unlike the `core/` directory, the `api/` directory is inherently coupled to infrastructure choices: FastAPI for web routing, SQLAlchemy/Asyncpg for database interactions, PyTesseract for OCR processing, and python-jose/bcrypt for authentication.

## Directory Structure

```text
api/
├── README.md                 # This documentation file
├── api_requirements.md       # Document detailing RESTful API endpoint requirements and constraints
├── main.py                   # The entry point for the FastAPI application
├── schemas.py                # Pydantic models (DTOs) for request/response validation
├── upload_lifecycle.md       # Documentation explaining the temporary receipt upload file lifecycle
├── adapters/                 # Driven Adapters linking to external systems
│   ├── alembic/              # Database migration environment
│   ├── auth/                 
│   │   └── security.py       # Password hashing (bcrypt) and token generation (jose/jwt) utilities
│   ├── database.py           # Initializes the SQLAlchemy AsyncEngine and session maker
│   ├── ocr/                  
│   │   ├── engine/           # Complex image processing pipeline
│   │   └── ocr_adapter.py    # Physical implementation of OcrPort using Tesseract/OpenCV
│   ├── orm.py                # SQLAlchemy classical mapping (binds domain dataclasses to tables)
│   └── repositories/         # Concrete SQLAlchemy implementations of core abstract Ports
│       ├── basket_repository_impl.py
│       ├── budget_repository_impl.py
│       ├── item_repository_impl.py
│       ├── receipt_repository_impl.py
│       └── user_repository_impl.py
├── dependencies/             # FastAPI Dependency Injection definitions
│   ├── auth.py               # `get_current_user` dependency for JWT validation and route protection
│   └── database.py           # Yields active database sessions and repository instances
└── routes/                   # Driving Adapters (FastAPI HTTP endpoints)
    ├── __init__.py
    ├── analytics.py          # Aggregate spending trends and inflation insights
    ├── auth.py               # User authentication (login, register, me)
    ├── basket.py             # Inflation basket item and period management
    ├── budget.py             # User budget tracking and snapshots
    ├── item.py               # Item-level CRUD and basket toggling
    └── receipt.py            # Receipt uploads, OCR results, and history
```

### `adapters/` (Driven Adapters)
Contains the concrete implementations that the core business logic uses to interact with external systems. 
- **`database.py`**: Handles connecting to the PostgreSQL database.
- **`orm.py`**: Responsible for SQLAlchemy's classical mapping, binding the pure Python dataclasses from `core/domain/models.py` to the database tables metadata.
- **`alembic/`**: Houses the database migration environment and version files.
- **`auth/`**: Infrastructure utilities for generating password hashes (`bcrypt`) and encoding/decoding access tokens (`jose/jwt`).
- **`ocr/`**: Contains the physical implementation of the `OcrPort` (`ocr_adapter.py`) using Tesseract and OpenCV, alongside the complex image processing pipeline inside the `engine/` subdirectory.
- **`repositories/`**: Contains the concrete SQLAlchemy implementations of the abstract Ports defined in `core/ports/`. These classes (e.g., `UserRepositoryImpl`, `ReceiptRepositoryImpl`) translate high-level commands into actual async SQL queries.

### `dependencies/` (Dependency Injection)
Configures FastAPI's Dependency Injection system. It acts as the "glue" that instantiates the concrete adapters (like repositories) and provides them to the routes via `Depends()`.
- **`database.py`**: Yields active instances of database sessions and concrete Repository classes (e.g. `get_receipt_repository`, `get_item_repository`).
- **`auth.py`**: Provides the `get_current_user` dependency to validate tokens and protect API endpoints, enforcing multi-tenancy.

### `routes/` (Driving Adapters)
Contains the FastAPI web endpoints that receive HTTP requests from external clients.
- These route handlers map incoming API Requests (DTOs) into pure Domain entities, request Repository instances via FastAPI `Depends()`, and then invoke the `core/services/` to orchestrate business logic. They represent the primary entry point for frontend components or external API consumers.

### Top-Level Files
- **`main.py`**: The main execution script. It wires together the routers from `routes/`, configures CORS middleware, and handles application lifecycles.
- **`schemas.py`**: Houses the API-specific Pydantic schemas (DTOs) used for FastAPI request validation and response serialization.
- **`api_requirements.md`**: Provides a clear spec sheet for all API routes, expected payload structures, and core architectural rules.
- **`upload_lifecycle.md`**: Detailed documentation explaining how temporary image files are processed and then deleted from the server.

---

## Suggestions for Future MVP Improvements (Hexagonal Architecture)

1. **Standardized Error Handling (Exception Adapters)**: Currently, HTTP exceptions are scattered throughout the route handlers. Implementing a centralized exception handler middleware (a cross-cutting concern adapter) that maps core domain exceptions (e.g., `EntityNotFound`, `InvalidDataException`) to standardized RESTful HTTP responses would further decouple the web layer from the domain.
2. **Dependency Injection Refinement**: The current FastApi `Depends()` setup directly instantiates repository adapters using the database session. A more robust DI container approach (like `dependency-injector`) could cleanly manage the injection of ports without tying the routers directly to SQLAlchemy specific instantiation.
3. **Environment Configuration Management**: Update `core/config.py` to use Pydantic V2 `ConfigDict` properly (resolving the current deprecation warning) to load API keys, DB urls, and JWT secrets safely on boot.
4. **App Lifespan Management**: Refactor `main.py` to use the modern FastAPI `lifespan` handler (replacing the deprecated `@app.on_event("startup")`) to gracefully boot and shutdown the database engine and the background OCR workers.
