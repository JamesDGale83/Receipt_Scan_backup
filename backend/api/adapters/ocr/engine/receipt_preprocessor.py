import cv2
import numpy as np
import os
import pytesseract
from datetime import datetime
from typing import Tuple, Optional, Dict

class ReceiptPreprocessor:
    def __init__(self, target_dpi: int = 300):
        self.target_dpi = target_dpi
        
        # Filter Parameters
        self.bilateral_d = 5
        self.bilateral_sigma_color = 30
        self.bilateral_sigma_space = 30
        
        # Adaptive Threshold Parameters
        self.thresh_max_val = 255
        self.thresh_method = cv2.ADAPTIVE_THRESH_GAUSSIAN_C
        self.thresh_type = cv2.THRESH_BINARY
        self.thresh_block_size = 41
        self.thresh_C = 11
        
        # Canny Parameters (for perspective transform)
        self.canny_threshold1 = 50
        self.canny_threshold2 = 150
        
        # Rescaling Parameters
        self.target_width = 1500
        
        # Text Enhancement Parameters (Erosion)
        self.morph_kernel_size = (2, 2)

    def grayscale_and_filter(self, image: np.ndarray) -> np.ndarray:
        """
        Convert to grayscale and apply bilateral filtering to reduce noise 
        while keeping edges sharp.
        """
        # Convert to grayscale if not already
        if len(image.shape) == 3:
            gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
        else:
            gray = image

        # Bilateral Filtering:
        # d=9: Diameter of each pixel neighborhood
        # sigmaColor=75: Filter sigma in the color space
        # sigmaSpace=75: Filter sigma in the coordinate space
        # These values are standard for noise removal while preserving edges
        filtered = cv2.bilateralFilter(gray, self.bilateral_d, self.bilateral_sigma_color, self.bilateral_sigma_space)
        return filtered

    def adaptive_threshold(self, image: np.ndarray) -> np.ndarray:
        """
        Apply adaptive thresholding to handle uneven lighting.
        """
        # Adaptive Gaussian Thresholding:
        # 255: Max value
        # ADAPTIVE_THRESH_GAUSSIAN_C: Algorithm to use
        # THRESH_BINARY: Threshold type
        # 11: Block size (neighborhood size)
        # 2: Constant subtracted from the mean
        thresh = cv2.adaptiveThreshold(
            image, self.thresh_max_val, self.thresh_method, 
            self.thresh_type, self.thresh_block_size, self.thresh_C
        )
        return thresh

    def deskew(self, image: np.ndarray, image_to_transform: Optional[np.ndarray] = None) -> np.ndarray:
        """
        Detect skew angle of text from 'image' and rotate it to correct it.
        If 'image_to_transform' is provided, apply the rotation to it instead.
        """
        # Invert image (text becomes white, background black) for contour detection
        coords = np.column_stack(np.where(image > 0))
        
        # MinAreaRect returns (center(x, y), (width, height), angle of rotation)
        angle = cv2.minAreaRect(coords)[-1]
        
        # Adjust angle to standard rotation logic
        if angle < -45:
            angle = -(90 + angle)
        else:
            angle = -angle
            
        # Safety check: If angle is too large (> 45), it likely means we picked up a long vertical edge 
        # or the receipt is landscape. For now, assume user takes portrait photos and ignore large rotations.
        if abs(angle) > 45:
             angle = 0
             
        # Rotate the image
        target_image = image_to_transform if image_to_transform is not None else image
        (h, w) = target_image.shape[:2]
        center = (w // 2, h // 2)
        M = cv2.getRotationMatrix2D(center, angle, 1.0)
        rotated = cv2.warpAffine(target_image, M, (w, h), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
        
        return rotated

    def rescale(self, image: np.ndarray) -> np.ndarray:
        """
        Rescale image to ensure text is large enough for OCR (aiming for 30-48px height for chars).
        Often doubling the size (if < 300 dpi equivalent) helps.
        """
        # Simple heuristic: resize if image is too small
        # Assuming a standard receipt width of ~3 inches. 
        # 3 inches * 300 DPI = 900 pixels width.
        (h, w) = image.shape[:2]
        
        if w < self.target_width:
            scale_ratio = self.target_width / float(w)
            new_h = int(h * scale_ratio)
            resized = cv2.resize(image, (self.target_width, new_h), interpolation=cv2.INTER_CUBIC)
            return resized
        
        return image

    def enhance_text(self, image: np.ndarray) -> np.ndarray:
        """
        Apply morphological erosion to thicken text lines (make them darker).
        """
        kernel = np.ones(self.morph_kernel_size, np.uint8)
        # Erosion makes dark regions (text) grow and light regions shrink
        eroded = cv2.erode(image, kernel, iterations=1)
        return eroded

    def remove_small_noise(self, image: np.ndarray, min_size: int = 10) -> np.ndarray:
        """
        Remove small connected components (noise) from a binary image.
        Assumes white background and black text (or vice versa, handled by finding components).
        We usually work with white text on black background for contours/components in OpenCV,
        so we might need to invert.
        """
        # Ensure image is binary
        # Invert image so text/noise is white (255) and background is black (0)
        # Assuming input 'image' is standard (black text on white background) -> Invert it.
        # If input is already inverted (white text), don't invert. 
        # By convention in this pipeline, 'final_image' is usually black text on white.
        
        inverted = cv2.bitwise_not(image)
        
        # Find all connected components (white blobs on black background)
        num_labels, labels, stats, centroids = cv2.connectedComponentsWithStats(inverted, connectivity=8)
        
        # Create a mask of components that are large enough
        # stats[i, cv2.CC_STAT_AREA] is the area
        # Label 0 is the background, so we ignore it or handle it separately.
        
        cleaned_inverted = np.zeros_like(inverted)
        
        for i in range(1, num_labels): # Start from 1 to skip background
            area = stats[i, cv2.CC_STAT_AREA]
            if area >= min_size:
                 cleaned_inverted[labels == i] = 255
                 
        # Invert back to original (black text on white background)
        cleaned = cv2.bitwise_not(cleaned_inverted)
        return cleaned

    def perspective_transform(self, image: np.ndarray) -> np.ndarray:
        """
        Attempt to detect the 4 corners of the receipt and warp perspective.
        Note: This is brittle on complex backgrounds and assumes the receipt 
        is the largest contour with 4 points.
        """
        # Edge detection
        edged = cv2.Canny(image, self.canny_threshold1, self.canny_threshold2)
        
        # Find contours
        cnts, _ = cv2.findContours(edged.copy(), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
        cnts = sorted(cnts, key=cv2.contourArea, reverse=True)[:5]
        
        receipt_cnt = None
        for c in cnts:
            # Approximate the contour
            peri = cv2.arcLength(c, True)
            approx = cv2.approxPolyDP(c, 0.02 * peri, True)
            
            # If our approximated contour has 4 points, we can assume it's the receipt
            if len(approx) == 4:
                receipt_cnt = approx
                break
        
        if receipt_cnt is None:
            # Failed to detect 4 corners, return original
            return image
            
        # Reshape to (4, 2) and order points: tl, tr, br, bl
        pts = receipt_cnt.reshape(4, 2)
        rect = self._order_points(pts)
        (tl, tr, br, bl) = rect
        
        # Compute width of new image
        widthA = np.sqrt(((br[0] - bl[0]) ** 2) + ((br[1] - bl[1]) ** 2))
        widthB = np.sqrt(((tr[0] - tl[0]) ** 2) + ((tr[1] - tl[1]) ** 2))
        maxWidth = max(int(widthA), int(widthB))
        
        # Compute height of new image
        heightA = np.sqrt(((tr[0] - br[0]) ** 2) + ((tr[1] - br[1]) ** 2))
        heightB = np.sqrt(((tl[0] - bl[0]) ** 2) + ((tl[1] - bl[1]) ** 2))
        maxHeight = max(int(heightA), int(heightB))
        
        # Construct set of destination points to obtain a "birds eye view"
        dst = np.array([
            [0, 0],
            [maxWidth - 1, 0],
            [maxWidth - 1, maxHeight - 1],
            [0, maxHeight - 1]], dtype="float32")
            
        # Compute perspective transform matrix and apply it
        M = cv2.getPerspectiveTransform(rect, dst)
        warped = cv2.warpPerspective(image, M, (maxWidth, maxHeight))
        
        return warped

    def _order_points(self, pts):
        """
        Order points: top-left, top-right, bottom-right, bottom-left
        """
        rect = np.zeros((4, 2), dtype="float32")
        
        # tl has smallest sum, br has largest sum
        s = pts.sum(axis=1)
        rect[0] = pts[np.argmin(s)]
        rect[2] = pts[np.argmax(s)]
        
        # tr has smallest diff, bl has largest diff
        diff = np.diff(pts, axis=1)
        rect[1] = pts[np.argmin(diff)]
        rect[3] = pts[np.argmax(diff)]
        
        return rect

    def _save_run_info(self, debug_dir: str):
        """
        Save the processing parameters and run info to a markdown file in the debug directory.
        """
        info_path = os.path.join(debug_dir, "run_info.md")
        timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        
        content = f"""# Processing Run Info
Timestamp: {timestamp}

## Parameters

### Bilateral Filter
- d: {self.bilateral_d}
- sigmaColor: {self.bilateral_sigma_color}
- sigmaSpace: {self.bilateral_sigma_space}

### Rescaling
- Target Width: {self.target_width} px

### Adaptive Thresholding
- Max Value: {self.thresh_max_val}
- Method: {self.thresh_method} (cv2.ADAPTIVE_THRESH_GAUSSIAN_C)
- Type: {self.thresh_type} (cv2.THRESH_BINARY)
- Block Size: {self.thresh_block_size}
- C: {self.thresh_C}

### Perspective Transform (Canny Edge)
- Threshold 1: {self.canny_threshold1}
- Threshold 2: {self.canny_threshold2}

### Text Enhancement (Erosion)
- Kernel Size: {self.morph_kernel_size}

### Noise Removal
- Method: Connected Component Analysis
- Min Component Size: 10 px (hardcoded in process_receipt)

## Pipeline Sequence
1. Perspective Transform (if applicable)
2. Grayscale & Bilateral Filter
3. Rescale (to target width {self.target_width}px)
4. Deskew (Calculate skew from temp threshold, apply to grayscale)
5. Adaptive Thresholding (Post-deskew)
6. Morphological Opening (Salt-and-pepper noise removal)
7. Small Noise Removal (Connected Components < 10px)
"""
        try:
            with open(info_path, "w") as f:
                f.write(content)
            print(f"Saved run metadata to {info_path}")
        except Exception as e:
            print(f"Failed to save run info: {e}")

    def crop_to_content(self, image: np.ndarray) -> Tuple[np.ndarray, Optional[np.ndarray]]:
        """
        Crop the image to the receipt paper area.
        Assumes the receipt is a light object on a darker background.
        """
        try:
            # work on grayscale
            if len(image.shape) == 3:
                gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
            else:
                gray = image
            
            # 1. Heavy Blur to remove text details/noise
            blurred = cv2.GaussianBlur(gray, (25, 25), 0)
            
            # 2. Threshold to find bright regions (Paper)
            # Standard Binary Threshold (Not inverted) because paper is bright
            # Using Otsu to find the separator
            _, thresh = cv2.threshold(blurred, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
            
            # 3. Find Contours
            cnts, _ = cv2.findContours(thresh, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
            
            if not cnts:
                return image, thresh
                
            # 4. Find Largest Contour (The Receipt)
            c = max(cnts, key=cv2.contourArea)
            
            x, y, w, h = cv2.boundingRect(c)
            
            h_img, w_img = image.shape[:2]
            total_area = h_img * w_img
            crop_area = w * h
            
            # Sanity Check: If the "paper" is tiny (<10% of image), detection probably failed.
            if crop_area < 0.10 * total_area:
                print("Largest contour too small to be receipt. Skipping crop.")
                return image, thresh

            # Add padding
            padding = 20
            x = max(0, x - padding)
            y = max(0, y - padding)
            w = min(w_img - x, w + 2*padding)
            h = min(h_img - y, h + 2*padding)
            
            print(f"Cropping to paper: x={x}, y={y}, w={w}, h={h}")
            
            debug_mask = cv2.cvtColor(gray, cv2.COLOR_GRAY2BGR)
            cv2.rectangle(debug_mask, (x, y), (x+w, y+h), (0, 255, 0), 10)
            
            return image[y:y+h, x:x+w], debug_mask

        except Exception as e:
            print(f"Crop to content failed: {e}")
            return image, None

    def process_receipt(self, image_path_or_array: any, save_debug: bool = False) -> Dict[str, np.ndarray]:
        """
        Orchestrate the entire pipeline.
        Accepts likely a file path (str) but could be modified to accept numpy array.
        Ideally for API usage we should support raw bytes or numpy array. 
        For now if it's a string treat as path.
        """
        # Load image
        if isinstance(image_path_or_array, str):
            original = cv2.imread(image_path_or_array)
            if original is None:
                raise ValueError(f"Could not load image at {image_path_or_array}")
        elif isinstance(image_path_or_array, np.ndarray):
            original = image_path_or_array
        else:
             raise ValueError("Example usage requires path or numpy array")

        processed = original.copy()

        # Step 1: Perspective Transform (try to flatten first)
        try:
           warped = self.perspective_transform(processed)
           if warped is not None:
               processed = warped
        except Exception as e:
            print(f"Perspective transform failed, skipping: {e}")

        # Step 2: Content Cropping (Remove large empty margins)
        processed, crop_mask = self.crop_to_content(processed)
        
        # Step 3: Grayscale & Filter
        filtered = self.grayscale_and_filter(processed)
        
        # Step 3: Rescaling
        rescaled = self.rescale(filtered)
        
        # Step 4: Deskewing
        # Create a TEMPORARY thresholded image just for skew detection.
        temp_thresholded = self.adaptive_threshold(rescaled)
        inverted = cv2.bitwise_not(temp_thresholded)
        
        # Rotate the grayscale (rescaled) image based on the skew found in 'inverted'
        deskewed_grayscale = self.deskew(inverted, image_to_transform=rescaled)
        
        
        # Step 5: Noise Cleanup (Morphology & Component Filtering)
        kernel = np.ones(self.morph_kernel_size, np.uint8)
        # Morphological opening (good for small salt-and-pepper noise)
        opened = cv2.morphologyEx(deskewed_grayscale, cv2.MORPH_OPEN, kernel)

        # Step 6: Final Thresholding on the Deskewed Image
        final_thresholded = self.adaptive_threshold(opened)
        
        # Step 7: Connected Component Analysis to remove anything smaller than X pixels
        # 10 pixels is a safe bet for 300dpi (periods are usually ~15-20px area)
        final_image = self.remove_small_noise(final_thresholded, min_size=10)
        
        # Step 8: Text Enhancement (Thicken lines)
        # Apply slight erosion to thicken characters for better OCR
        final_image = self.enhance_text(final_image)

        if save_debug:
            # Create debug directory with timestamp in backend/debug_runs
            debug_base = os.path.join(os.path.dirname(os.path.abspath(__file__)), "debug_runs")
            timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
            debug_dir = os.path.join(debug_base, f"run_{timestamp}")
            os.makedirs(debug_dir, exist_ok=True)
            print(f"Saving debug images to: {debug_dir}")

            cv2.imwrite(os.path.join(debug_dir, "debug_1_original.jpg"), original)
            if 'warped' in locals(): cv2.imwrite(os.path.join(debug_dir, "debug_2_warped.jpg"), warped)
            cv2.imwrite(os.path.join(debug_dir, "debug_2a_cropped.jpg"), processed)
            if crop_mask is not None: cv2.imwrite(os.path.join(debug_dir, "debug_2b_crop_mask.jpg"), crop_mask)
            cv2.imwrite(os.path.join(debug_dir, "debug_3_filtered.jpg"), filtered)
            cv2.imwrite(os.path.join(debug_dir, "debug_4_rescaled.jpg"), rescaled)
            cv2.imwrite(os.path.join(debug_dir, "debug_5_deskewed_grayscale.jpg"), deskewed_grayscale)
            cv2.imwrite(os.path.join(debug_dir, "debug_6_opened.jpg"), opened)
            cv2.imwrite(os.path.join(debug_dir, "debug_7_thresholded.jpg"), final_thresholded)
            cv2.imwrite(os.path.join(debug_dir, "debug_8_final_cleaned.jpg"), final_image)
            
            # Save run info
            self._save_run_info(debug_dir)
            

        else:
            debug_dir = None

        return {
            "binary": final_image
        }, debug_dir
