import 'dart:io';
import 'package:dio/dio.dart';
import '../core/api_client.dart';

class ReceiptService {
  final Dio _api = ApiClient.instance;

  Future<String?> uploadReceipt(File image) async {
    try {
      String fileName = image.path.split('/').last;
      FormData formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(image.path, filename: fileName),
      });

      final response = await _api.post('/scan-receipt', data: formData);
      if (response.statusCode == 200) {
        return response.data['task_id'];
      }
      return null;
    } catch (e) {
      print('Upload error: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> checkScanStatus(String taskId) async {
    try {
      final response = await _api.get('/scan-receipt/status/$taskId');
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      print('Check status error: $e');
      return null;
    }
  }

  Future<List<dynamic>?> getRecentReceipts({int limit = 50}) async {
    try {
      final response = await _api.get('/receipts/', queryParameters: {'limit': limit});
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      print('Get receipts error: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getReceiptDetails(int recId) async {
    try {
      final response = await _api.get('/receipts/$recId');
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      print('Get receipt details error: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getReceiptDateRange() async {
    try {
      final response = await _api.get('/receipts/date-range');
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      print('Get receipt date range error: $e');
      return null;
    }
  }
}
