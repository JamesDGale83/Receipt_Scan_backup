# OCR Accuracy Scoring

This document explains how to measure the accuracy of the ReceiptScan OCR pipeline.

## Overview

The `ocr_accuracy_test.py` script calculates an accuracy percentage by comparing the OCR output from your debug runs against a manually verified "Ground Truth" text file.

It provides two key metrics:
1.  **Baseline Accuracy**: The score from the *oldest* debug run found.
2.  **Current Accuracy**: The score from the *newest* debug run found.

This allows you to instantly see if recent changes (like image processing tweaks) have improved or regressed the model.

## Prerequisites

-   **Ground Truth File**: Located at `backend/ocr/sample_img/aldi_reciept_contents.txt`.
-   **Debug Runs**: Located in `backend/ocr/debug_runs/`. The script automatically finds these.

## How to Run

From the `backend` directory:

```bash
./.venv/bin/python -m ocr.ocr_accuracy_test
```

From the `backend/ocr` directory:

```bash
../.venv/bin/python ocr_accuracy_test.py
```

## How Accuracy is Calculated

The script uses Python's `difflib.SequenceMatcher` to calculate a similarity ratio between the Ground Truth text and the OCR Output text.

-   **Formula**: `Ratio * 100`
-   **100%**: Perfect match.
-   **0%**: No common characters.

## Interpreting Results

Output Example:

```text
Ground Truth loaded from: sample_img/aldi_reciept_contents.txt
--------------------------------------------------
Oldest Run (Baseline): run_20260205_191734
Accuracy Score: 85.12%
--------------------------------------------------
Latest Run (Current): run_20260211_165735
Accuracy Score: 92.45%
--------------------------------------------------
RESULT: IMPROVEMENT of +7.33%
```

-   **IMPROVEMENT**: Good job! Your changes helped.
-   **REGRESSION**: Warning! Your recent changes made OCR worse.
-   **No change**: The output is identical to the baseline.
