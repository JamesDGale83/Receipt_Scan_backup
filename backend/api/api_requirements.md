# Receipt App API Requirements

## Overview

This document outlines the RESTful API endpoints for the receipt management application.

### Core Constraints

* **Multi-tenancy:** All endpoints (except registration/login) must verify the `userID` from the JWT.
* **Data Types:** Financial fields (`itemPrice`, `recTotal`, `budgetLimit`) must be handled as decimals, reflecting `float(6,2)` and `float(8,2)` database fields.
* **Architecture:** Split backend (API/Core). All pure business logic resides in the `core/` directory, while OCR implementations, database repositories, HTTP endpoints, and schemas are located in the `api/` adapters layer following Hexagonal Architecture.

---

## 1. Authentication (`/auth`)

Handles secure user lifecycle and identity verification.

| Method | Endpoint | Description |
| --- | --- | --- |
| `POST` | `/auth/register` | Create a new user record; ensures `userName` and `userMail` are unique. |
| `POST` | `/auth/login` | Authenticate and return a JWT containing the `userID`. |
| `POST` | `/auth/forgot-password` | Initiate password reset via `userMail` verification. |
| `GET` | `/auth/me` | Retrieve profile; **must verify** `userID` from token to return `userName` and `userMail`. |

---

## 2. Receipt Management (`/receipts`)

Handles receipt uploads and the asynchronous OCR processing queue.

| Method | Endpoint | Description |
| --- | --- | --- |
| `POST` | `/receipts` | Upload image; **must verify** `userID` to assign the record to the correct owner. Returns `202 Accepted`. |
| `GET` | `/receipts/{recID}/status` | Check OCR progress; **must verify** that `recID` belongs to the authenticated `userID`. |
| `GET` | `/receipts` | List all receipts; **must filter** results strictly by the authenticated `userID`. |
| `GET` | `/receipts/{recID}` | Retrieve details; **must verify** `recID` ownership before returning data. |
| `PATCH` | `/receipts/{recID}` | Update metadata; **must verify** ownership via `userID` before modifications. |
| `DELETE` | `/receipts/{recID}` | Permanent removal; **must verify** `userID` owns the receipt before deleting it and its items. |
| `GET` | `/receipts/{recID}/items` | List items; **must verify** `recID` belongs to the `userID`. |
| `POST` | `/receipts/{recID}/items` | Add item; **must verify** ownership of target receipt via `userID`. |

---

## 3. Item Maintenance & Queries (`/items`)

Granular control over individual line items and historical data.

| Method | Endpoint | Description |
| --- | --- | --- |
| `GET` | `/items/{itemID}` | Fetch details; **must verify** `itemID` is linked to a receipt owned by the `userID`. |
| `PUT` | `/items/{itemID}` | Edit item; **must verify** ownership of `itemID` via `userID` before updating. |
| `PATCH` | `/items/{itemID}/basket` | Toggle `inBasket`; **must verify** `itemID` belongs to the authenticated `userID`. |
| `DELETE` | `/items/{itemID}` | Remove item; **must verify** `itemID` ownership via `userID`. |
| `GET` | `/items/by-period` | Time-range query; **must filter** results by authenticated `userID`. |
| `GET` | `/items/compare-prices` | Price comparison; **must verify** identity to compare prices within user's own data. |

---

## 4. Basket & Price Analysis (`/basket`)

Manages the user's active shopping basket and price comparison timeframe.

| Method | Endpoint | Description |
| --- | --- | --- |
| `GET` | `/basket/status` | Fetch dates; **must verify** `userID` to return user-specific `basketStart` and `basketEnd`. |
| `PATCH` | `/basket/period` | Update dates; **must verify** ownership of the basket record via `userID`. |
| `POST` | `/basket/reset` | Clear period; **must verify** `userID` to reset only their specific window. |
| `GET` | `/basket/items` | List items; **must filter** for `inBasket = true` specifically for the authenticated `userID`. |
| `GET` | `/basket/analysis` | Price analysis; **must verify** `userID` to join items and basket data for that specific user. |

---

## 5. Budget Management & Analytics (`/budgets`)

Monitors spending limits and tracks historical trends.

| Method | Endpoint | Description |
| --- | --- | --- |
| `GET` | `/budgets/active` | Current budget; **must verify** `userID` to return correct `budgetLimit` and `budgetTotal`. |
| `PATCH` | `/budgets/period` | Update cycle; **must verify** user owns the budget record via `userID`. |
| `PUT` | `/budgets/limit` | Set limit; **must verify** ownership via `userID` before updating `budgetLimit`. |
| `GET` | `/budgets/history` | List past budgets; **must filter** strictly by the authenticated `userID`. |
| `GET` | `/budgets/{budgetID}/summary` | Specific snapshot; **must verify** that `budgetID` belongs to the requester's `userID`. |
| `GET` | `/analytics/spending-trends` | Aggregated trends; **must verify** `userID` for historical calculation. |

---

## Implementation Checklist

* [ ] **JWT Middleware:** Extract `userID` from token for all non-auth requests.
* [ ] **SQL Hardening:** Ensure `WHERE userID = :authenticated_id` is present in every database query.
* [ ] **OCR Worker:** Ensure all Tesseract logic is contained within the API adapters (`api/adapters/ocr`) and implements the abstract `OcrPort` defined in the Core repository.
* [ ] **Cleanup:** Ensure temporary images in the OCR engine debug folders or `/tmp/` are deleted automatically or disabled in production.
