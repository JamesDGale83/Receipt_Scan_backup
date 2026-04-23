# Queue Architecture: MVP vs. Production

This document outlines the trade-offs of using a lightweight, in-memory `asyncio.Queue` for background OCR processing, and contrasts it with a robust, production-ready queue architecture.

## The MVP Approach: In-Memory `asyncio.Queue`

In this approach, FastAPI runs a background coroutine (`ocr_worker`) that continuously polls an internal `asyncio.Queue`. When a user uploads a receipt, the `/scan-receipt` endpoint pushes the image into this queue and returns a `task_id`.

### Advantages for MVP
* **Zero Dependencies**: Requires no additional infrastructure (like Redis, RabbitMQ, or Celery).
* **Easy to Deploy**: Everything runs within the single FastAPI process.
* **Instant Start**: No need to configure message brokers or separate worker processes.

### Drawbacks & Risks
1. **Single Point of Failure (Data Loss)**: The queue lives entirely in the server's RAM. If the FastAPI process crashes, restarts, or is terminated, **all pending OCR tasks and completed results are instantly lost**. Users will be stuck polling indefinitely or have to re-upload.
2. **Cannot Scale Horizontally**: If traffic increases and you need to run multiple instances of your API (e.g., using `uvicorn --workers 4` or load balancing across multiple servers), **each worker has its own isolated queue**. Worker A cannot process jobs submitted to Worker B.
3. **Memory Leaks**: Because we store `ocr_results` (the JSON output) in a global dictionary, this dictionary will grow indefinitely unless we actively write logic to expire/purge old task IDs.
4. **Performance Bottlenecks**: Python's Global Interpreter Lock (GIL) limits true multi-threading. Very CPU-intensive tasks (like running Tesseract OCR) can starve the event loop, potentially making the actual FastAPI endpoints slow or unresponsive if not handled carefully (e.g., offloading to `asyncio.to_thread()`).

---

## The Production-Ready Alternative: Celery + Redis

In an enterprise environment, background processing is decoupled from the web server using a Message Broker (Redis or RabbitMQ) and a Distributed Task Queue (Celery).

### How It Works
1. FastAPI receives the image and sends a "message" containing the image data (or file path) into **Redis**. 
2. A completely separate **Celery Worker process** explicitly listens to Redis, picks up the job, runs the OCR, and saves the JSON result back into Redis.

### Why It Fixes the Drawbacks
1. **Persistence & Fault Tolerance**: Redis can be configured to persist data to disk. If the Celery worker crashes, the message remains safely in Redis until a worker restarts and successfully completes it.
2. **Horizontal Scalability**: You can spin up 10 FastAPI instances and 20 Celery workers. They all share the exact same queue via Redis. If the OCR queue gets backlogged, you simply boot up more worker servers.
3. **Automatic Cleanup**: Redis allows you to set a TTL (Time-To-Live) on task results, so completed OCR JSON automatically deletes itself after an hour, preventing memory leaks.
4. **No Event Loop Starvation**: Celery workers run in completely separate OS processes, meaning heavy CPU work has absolutely zero impact on the responsiveness of your FastAPI web endpoints.
