# Core Domain Layer

The `core` directory is the **inner ring** of our Hexagonal Architecture. It encapsulates the pure business logic, domain models, and the abstract interfaces (ports) that define how the application interacts with the outside world.

A fundamental rule of this architecture is **dependency inversion**: the `core` directory MUST NOT import anything from the `api` directory or any infrastructure-specific libraries (like SQLAlchemy, FastAPI, or Tesseract). It defines the *what*, while the outer layers define the *how*.

## Directory Structure

```text
core/
├── README.md                 # This documentation file
├── config.py                 # Core application configuration and environment variables
├── domain/                   # Pure business entities and basic data structures
│   ├── __init__.py
│   └── models.py             # Dataclasses representing core business objects (User, Receipt, Item, etc.)
├── ports/                    # Abstract interfaces (Protocols) that external adapters must implement
│   ├── basket_repository.py  # Interface for inflation basket data access
│   ├── budget_repository.py  # Interface for user budget data access
│   ├── item_repository.py    # Interface for handling individual receipt items
│   ├── ocr_port.py           # Interface for optical character recognition processing
│   ├── receipt_repository.py # Interface for receipt lifecycle data access
│   └── user_repository.py    # Interface for user authentication/lifecycle access
└── services/                 # Orchestration of business logic (Use Cases)
    ├── __init__.py           
    ├── analytics_service.py  # Logic for calculating inflation trends and replenishment cycles
    ├── basket_service.py     # Logic for syncing and managing the user's inflation basket
    ├── budget_service.py     # Logic for syncing and validating user budgets
    ├── item_service.py       # Logic for editing, deleting, and categorizing items
    ├── ocr_queue_service.py  # Background worker logic coordinating OCR with repositories
    ├── receipt_service.py    # Logic for uploading receipts, extracting data, and managing totals
    └── user_service.py       # Actions for creating users and verifying credentials
```

### `domain/`
Contains the pure business entities representing the core concepts of the ReceiptScan system.
- **`models.py`**: Defines standard Python `@dataclass` structures like `User`, `Receipt`, `Item`, `Budget`, and `InflationBasket`. These models are completely oblivious to databases or web schemas.

### `ports/`
Contains the abstract interfaces (using Python's `typing.Protocol`) that define the contracts the core domain expects the outside world to fulfill.
- By defining these, the domain dictates its needs without caring about *how* they are implemented. For instance, `receipt_repository.py` defines a `get_user_receipt` method, but it doesn't care if it's implemented via PostgreSQL or an in-memory test double.
- **`ocr_port.py`**: A specialized port defining the contract for extracting structural data from raw image bytes.

### `services/`
Contains the application's use cases. These functions orchestrate the actual business logic.
- They take in raw data (usually passed down from the FastAPI controllers), invoke the necessary Domain models, interact with the necessary Ports, enforce business constraints (like verifying ownership via `userID`), and return the result.
- **`ocr_queue_service.py`**: Coordinates the background execution of processing receipts. It links the `ocr_port` (text extraction) with the `receipt_repository` (database storage).

### Top-Level Files
- **`config.py`**: Houses the strict configuration requirements (like secret keys and DB urls), traditionally managed by Pydantic's `BaseSettings`.


---

## Suggestions for Future MVP Improvements (Hexagonal Architecture)

1. **Stricter Domain Isolation**: Ensure `core/services/` never leak concepts like HTTP status codes or FastAPI exceptions (`HTTPException`). Services should raise pure Python domain exceptions (e.g., `ValueError`, `PermissionError`, or custom classes like `ItemNotFoundError`), which are then translated by the `api/` layer.
2. **Domain-Driven Validation**: Shift validation logic closer to the `domain/` models. Instead of relying purely on Pydantic schemas in the `api/` layer to enforce business rules (like maximum `budgetLimit` amounts or valid `date` formatting), implement validation within the `domain/models.py` dataclasses upon instantiation.
3. **Refine the OCR Port Contract**: The `OcrPort` currently returns a tuple of raw item data and a date. This could be solidified into returning actual `core.domain.models.Item` dataclass instances to keep the data contract strongly typed strictly within the domain boundary.
4. **Decouple Queueing Infrastructure**: The `ocr_queue_service.py` currently relies on `asyncio.Queue` directly. To maintain strict port/adapter separation, consider defining a `QueuePort` in `core/ports/` and moving the actual `asyncio` or Redis queue implementation into the `api/adapters/` layer.
