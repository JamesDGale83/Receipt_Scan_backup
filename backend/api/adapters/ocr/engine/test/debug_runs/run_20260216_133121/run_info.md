# Processing Run Info
Timestamp: 2026-02-16 13:31:22

## Parameters

### Bilateral Filter
- d: 5
- sigmaColor: 30
- sigmaSpace: 30

### Rescaling
- Target Width: 1500 px

### Adaptive Thresholding
- Max Value: 255
- Method: 1 (cv2.ADAPTIVE_THRESH_GAUSSIAN_C)
- Type: 0 (cv2.THRESH_BINARY)
- Block Size: 41
- C: 11

### Perspective Transform (Canny Edge)
- Threshold 1: 50
- Threshold 2: 150

### Text Enhancement (Erosion)
- Kernel Size: (2, 2)

### Noise Removal
- Method: Connected Component Analysis
- Min Component Size: 10 px (hardcoded in process_receipt)

## Pipeline Sequence
1. Perspective Transform (if applicable)
2. Grayscale & Bilateral Filter
3. Rescale (to target width 1500px)
4. Deskew (Calculate skew from temp threshold, apply to grayscale)
5. Adaptive Thresholding (Post-deskew)
6. Morphological Opening (Salt-and-pepper noise removal)
7. Small Noise Removal (Connected Components < 10px)
