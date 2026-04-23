# Receipt Upload Lifecycle

This document explains the lifecycle of receipt image files within the application. These files are designed to be strictly **temporary** artifacts used to bridge the gap between the FastAPI web request and the asynchronous background OCR queue.

## 1. The Initial Upload (`backend/uploads/`)

When a user uploads a receipt image via the `POST /receipts` endpoint, the file is immediately saved to the `backend/uploads/` directory on the server.

*   **Unique Naming**: It is renamed using a UUID (e.g., `e4395b00-ab83-4a12-8742-1cc123456789.jpg`) to prevent file naming collisions between concurrent users.
*   **Visibility**: We save them to this specific directory rather than a hidden OS `/tmp/` directory so they are easily visible during local development and debugging.

## 2. The OCR Queue (`ocr_queue_service.py`)

Because running Tesseract OCR takes several seconds and blocks the event loop, the application does not process the image right away. Instead, the endpoint returns a `202 Accepted` status immediately and drops the file's path into an in-memory `asyncio.Queue`.

*   A background worker (`ocr_worker`) picks up the filepath from the queue and feeds the image bytes into the OCR engine asynchronously.

## 3. Automatic Deletion

As soon as the OCR worker finishes extracting the text and updating the database with the parsed items—the very last step in `process_receipt_job` is a `finally` block that automatically runs `os.remove(file_path)`.

*   **No Long-Term Storage**: The image is permanently deleted from the server, regardless of whether the OCR succeeded or failed. The application only persists the extracted line items and total cost in the database, not the original image.

## 4. The Safety Net (`janitor_worker`)

If the server crashes mid-processing, or a bug prevents the `finally` block from executing, a stray image might get left behind in the `backend/uploads/` folder.

*   **Cleanup Routine**: To prevent the server's hard drive from filling up over time, there is a `janitor_worker` running in the background. Once an hour, it sweeps the `uploads/` directory and deletes any "ghost files" that are older than 30 minutes.

Ultimately, these files are just ephemeral stepping stones to get the image data from the HTTP request into the background processing worker safely.
