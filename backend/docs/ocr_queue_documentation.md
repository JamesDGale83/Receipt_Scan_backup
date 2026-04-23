# OCR Queue Documentation

This document explicitly outlines how the lightweight, zero-dependency in-memory OCR queue is implemented in the FastAPI backend.

## Overview

To avoid blocking the main server thread during lengthy OCR operations, the backend uses an asynchronous background worker centered around an `asyncio.Queue()`. When a user requests to scan a receipt, the server queues the image in memory and instantly returns a tracking token (`task_id`) that the frontend can use to poll for the completed receipt data.

## Architecture & Components

The implementation is broken down into two main components: the state management/worker (in `ocr_queue_service.py`), and the API routing logic (`main.py`).

### 1. The Queue Service (`backend/api/services/ocr_queue_service.py`)
This file holds the global state for the queue system and houses the continuously running worker.

- **`ocr_queue` (`asyncio.Queue`)**: A standard, non-blocking asynchronous queue. Receipt images, filenames, and their UUID task identifiers are placed here waiting to be read.
- **`ocr_results` (`Dict`)**: An in-memory dictionary that acts as our temporary database. It stores the live progress of each task. The keys are standard UUIDs (`task_id`), and the values contain the status (`pending`, `processing`, `completed`, `failed`), and eventually the parsed JSON payload.
- **`ocr_worker()`**: The core background coroutine. It sits in a `while True:` loop actively waiting for new items to drop into the `ocr_queue`. Once it gets an item:
  1. It updates `ocr_results` to show the image is `processing`.
  2. **Thread Offloading:** Because `getImageRawText` (which relies on PyTesseract & OpenCV) is extremely CPU-bound and synchronous, it utilizes `asyncio.to_thread(getImageRawText, ...)` to eject the heavy processing from the main async event loop.
  3. Once the threading pool is finished parsing the text, the items are stored inside `ocr_results` under `"status": "completed"`.

### 2. The API Endpoints (`backend/api/main.py`)
The endpoints act as the interface between the client and the queue.

- **Startup Event (`@app.on_event("startup")`)**: When FastAPI spins up, the `ocr_worker()` coroutine receives its own dedicated `asyncio.create_task()` wrapper, spinning it indefinitely in the background.
- **`POST /scan-receipt`**: Receives an `UploadFile`, reads it immediately into RAM (`file.read()`), generates a `task_id`, sets the initial tracking status to `pending`, and pushes the tuple to the `ocr_queue`. It instantly returns a 200 OK with the `task_id`.
- **`GET /scan-receipt/status/{task_id}`**: Polled periodically by the frontend. It performs a simple `O(1)` dictionary lookup in `ocr_results`. When processing safely concludes, it yields the extracted items array.

---

## The Request Flow

Here is a visual representation of how a single HTTP receipt scan request routes through the backend.

```mermaid
sequenceDiagram
    participant Client as Frontend
    participant API as FastAPI Router
    participant Queue as asyncio.Queue
    participant Worker as OCR Worker Loop
    participant Tesseract as PyTesseract (Threadpool)

    Client->>API: POST /scan-receipt (Upload image)
    API->>Queue: await put((task_id, file))
    API-->>Client: 200 OK { task_id, status: "pending" }
    
    rect rgb(0, 40, 0)
    Note right of Worker: Background Work Executing Independently
    Worker->>Queue: await get() (Pop task)
    Worker->>Tesseract: asyncio.to_thread(getImageRawText)
    Tesseract-->>Worker: Raw OCR Text
    Worker->>Tesseract: asyncio.to_thread(convertRawTextToInventory)
    Tesseract-->>Worker: JSON Item Array
    Worker->>Worker: Save state: status="completed"
    end
    
    loop Every 2 Seconds
        Client->>API: GET /scan-receipt/status/{task_id}
        API-->>Client: 200 OK { status: "processing" }
    end
    
    Client->>API: GET /scan-receipt/status/{task_id}
    API-->>Client: 200 OK { status: "completed", items: [...] }
```

## Testing Locally
To test the queue out locally without dealing with a frontend client, you can utilize the `backend/test_queue.py` script.

Make sure your virtual environment is active and running the uvicorn server:
```bash
source .venv/bin/activate
export DATABASE_URL="sqlite:///./receipts.db"
export PYTHONPATH=$PYTHONPATH:$(pwd)/api
python api/main.py
```

Then, run the test script in a separate terminal:
```bash
python test_queue.py
```
This script acts identically to the client by submitting `aldi_reciept.JPG` directly into the `POST /scan-receipt` router, capturing the `task_id`, and looping polling endpoints automatically until it prints the final output payload.
