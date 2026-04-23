# OCR Pipeline Architecture

The OCR module handles converting raw receipt images into structured JSON data. It is primarily composed of two core files: `receipt_preprocessor.py` (which handles computer vision) and `ocr_service.py` (which handles text extraction and regex mapping).

---

## 1. `receipt_preprocessor.py`
This file contains the `ReceiptPreprocessor` class, which uses OpenCV (`cv2`) to clean and standardize the image before it is passed to Tesseract. 

Because receipts are often crumpled, poorly lit, or photographed at an angle, this file runs a strict pipeline (inside `process_receipt()`) to maximize OCR accuracy:

1. **Perspective Transform (`perspective_transform`)**: Attempts to detect the 4 corners of the receipt using Edge Detection (Canny) and warps the image so that the receipt becomes a flat, top-down rectangle.
2. **Content Cropping (`crop_to_content`)**: Drops dark background noise around the receipt paper boundary.
3. **Grayscale & Bilateral Filtering (`grayscale_and_filter`)**: Removes color and smooths out noise while preserving the sharp edges of the text.
4. **Rescaling (`rescale`)**: Upscales the image (targeting a 1500px width) to ensure the characters are physically large enough (30-48px height) for Tesseract to read.
5. **Deskewing (`deskew`)**: Calculates the rotation angle (slant) of the text and rotates the image perfectly horizontal.
6. **Adaptive Thresholding (`adaptive_threshold`)**: Binarizes the image (pure black and white) using local neighborhoods to handle shadows or uneven lighting.
7. **Noise Removal (`remove_small_noise`)**: Uses Connected Component Analysis to delete any black dots/specks smaller than 10 pixels (which Tesseract often confuses for punctuation).
8. **Text Enhancement (`enhance_text`)**: Uses morphological erosion to artificially thicken/darken the lines of the text.

*(If `save_debug=True` is passed into `process_receipt`, it drops a snapshot of the image at every single step of this pipeline into `backend/ocr/debug_runs/`, grouped by a timestamp).*

---

## 2. `ocr_service.py`
This file acts as the primary API for the rest of the backend. It takes the clean, binary image from the preprocessor and runs Tesseract OCR and Regex on it.

### `getImageRawText()`
- Initializer function that converts raw bytes into a NumPy array and passes it to the `ReceiptPreprocessor`.
- Retrieves the fully cleaned binary image from the preprocessor.
- Calls `pytesseract.image_to_string` on the image using a strict Page Segmentation Mode (`--psm 4`) and a custom whitelist of characters allowed on receipts (`0-9`, `A-Z`, `$`, `%`, `/`, `.`, `,`).

### `convertRawTextToInventory()`
- Receives the raw string block returned by Tesseract.
- Extracts the receipt global date using a date Regex.
- Splits the block into separate lines and delegates line-by-line parsing to `_parse_single_text_source()`.

### `_parse_single_text_source()`
- Iterates through every line in the raw text until it hits a "Stop Anchor" (words like `SUBTOTAL`, `AMOUNT DUE`, or `TOTAL`), entirely ignoring the garbage text at the bottom of the receipt.
- Runs an Item Regex (`^(?:\d+\s+)?(.*?)\s+(\d+[\.,]\d{2})(?:\s+(F[A-Z]*))?$`) against each line to extract:
  1. The Item Name
  2. The Price
  3. Any "F" flags indicating if the item is Food (used for groceries).
- Returns the clean list of items as a Python dictionary.
