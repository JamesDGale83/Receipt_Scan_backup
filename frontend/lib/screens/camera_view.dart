import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import '../services/receipt_service.dart';

class CameraView extends StatefulWidget {
  const CameraView({super.key});

  @override
  State<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<CameraView> {
  final ImagePicker _picker = ImagePicker();
  File? _image;
  bool _isUploading = false;
  final ReceiptService _receiptService = ReceiptService();

  Future<void> _takePicture() async {
    final XFile? photo = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.rear,
      imageQuality: 85, // compress slightly for uploads
    );

    if (photo != null) {
      setState(() {
        _image = File(photo.path);
      });
    }
  }

  Future<void> _uploadReceipt() async {
    if (_image == null) return;
    
    setState(() {
      _isUploading = true;
    });

    try {
      final taskId = await _receiptService.uploadReceipt(_image!).timeout(
        const Duration(seconds: 15),
        onTimeout: () => null,
      );

      if (!mounted) return;

      if (taskId != null) {
        // Poll for status to handle non-receipt warning
        bool processed = false;
        int attempts = 0;
        
        while (attempts < 10 && !processed) {
          await Future.delayed(const Duration(seconds: 1));
          final status = await _receiptService.checkScanStatus(taskId);
          
          if (!mounted) return;

          if (status != null) {
            final state = status['status'];
            if (state == 'completed') {
              processed = true;
              setState(() => _isUploading = false);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Receipt processed successfully!')),
              );
              Navigator.pop(context);
            } else if (state == 'failed') {
              processed = true;
              setState(() => _isUploading = false);
              
              if (status['message'] == 'No receipt data found.') {
                _showNonReceiptWarning();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Processing failed: ${status['message']}')),
                );
                Navigator.pop(context);
              }
            }
          }
          attempts++;
        }

        if (!mounted) return;

        if (!processed) {
          // Timeout - just let it run in background
          setState(() => _isUploading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Receipt is processing in the background.')),
          );
          Navigator.pop(context);
        }
      } else {
        setState(() => _isUploading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to upload. Please try again.')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Network error: $e')),
        );
      }
    }
  }

  void _showNonReceiptWarning() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          "Invalid Image",
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold),
        ),
        content: Text(
          "This image does not contain a valid receipt. Please only upload clear photos of receipts.\n\nUploading non-receipt images clutters the system. Please don't do it again!",
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back to home
            },
            child: Text("I Understand", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }


  @override
  void initState() {
    super.initState();
    _takePicture(); // auto open camera when entering screen
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      body: SafeArea(
        child: Column(
          children: [
            /// 🏷 BRANDING HEADER (On Beige)
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SvgPicture.asset('images/logo.svg', height: 60),
                  Text(
                    'Capture Receipt',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),

            /// 🟩 GREEN AREA (Camera + Buttons)
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 30),
                    /// 📷 CAMERA PREVIEW AREA
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 25),
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(50),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Theme.of(context).scaffoldBackgroundColor.withAlpha(30), width: 1),
                        ),
                        child: Center(
                          child: _isUploading
                              ? Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    CircularProgressIndicator(color: Theme.of(context).scaffoldBackgroundColor),
                                    const SizedBox(height: 16),
                                    Text("Uploading Receipt...", style: TextStyle(color: Theme.of(context).scaffoldBackgroundColor)),
                                  ],
                                )
                              : _image == null
                                  ? Text(
                                      "Opening Camera...",
                                      style: TextStyle(color: Theme.of(context).scaffoldBackgroundColor),
                                    )
                                  : ClipRRect(
                                      borderRadius: BorderRadius.circular(20),
                                      child: Image.file(_image!),
                                    ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      /// 🔘 CUSTOM BOTTOM NAV BAR (On Green)
      bottomNavigationBar: Container(
        height: 100,
        color: Theme.of(context).colorScheme.primary,
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            /// 🔙 Back Button
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2),
                ),
                child: Icon(Icons.arrow_back, color: Theme.of(context).scaffoldBackgroundColor, size: 30),
              ),
            ),

            /// 📷 Refresh/Take Picture (No Outline)
            GestureDetector(
              onTap: _isUploading ? null : _takePicture,
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(Icons.camera_alt_outlined, color: Theme.of(context).scaffoldBackgroundColor, size: 40),
              ),
            ),

            /// 📤 Confirm Upload (Only if image taken)
            GestureDetector(
              onTap: _image != null && !_isUploading ? _uploadReceipt : null,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: _image != null && !_isUploading ? Theme.of(context).scaffoldBackgroundColor : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _image != null && !_isUploading ? Theme.of(context).scaffoldBackgroundColor : Theme.of(context).scaffoldBackgroundColor.withAlpha(50), 
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.cloud_upload_outlined, 
                  color: _image != null && !_isUploading ? Theme.of(context).colorScheme.primary : Theme.of(context).scaffoldBackgroundColor.withAlpha(50), 
                  size: 30,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
