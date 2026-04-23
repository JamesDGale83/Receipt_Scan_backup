# OCR Pipeline Usage

## 1. Setup

Ensure you are in the `backend` directory and have your virtual environment active.

```bash
cd backend
# If venv is not already active:
source .venv/bin/activate
# Or on Windows:
# .venv\Scripts\activate
python -m ocr.run_debug_pipeline
```

## 2. Running the Full Pipeline Verification

This script (`run_debug_pipeline.py`) processes a sample image (`ocr/sample_img/aldi_reciept.JPG`), runs it through the entire preprocessing and OCR pipeline, and exports the results.

**Output:**
-   **Run Folder**: Creates a new folder in `ocr/debug_runs/run_<TIMESTAMP>/`
    -   `inventory_output.json`: Structure data (name, price, category).
    -   `inventory_output.txt`: Human-readable list.
    -   `ocr_output.txt`: Raw text from Tesseract.
    -   `debug_*.jpg`: Intermediate processing steps (original, greyscale, thresholded, etc).
    -   `run_info.md`: Configuration parameters used for this run.

## 3. Checking Accuracy

To see how well the OCR is performing compared to the ground truth text file:

**Command:**
```bash
python -m ocr.ocr_accuracy_test
```

See [`ACCURACY_SCORING.md`](ACCURACY_SCORING.md) for more details.

## Troubleshooting

-   **ModuleNotFoundError**: Make sure you run with `python -m ocr.<script_name>` from the `backend` folder, NOT from inside the `ocr` folder.
-   **ImportError**: Ensure your `.venv` is active and dependencies are installed (`pip install -r requirements.txt`).
