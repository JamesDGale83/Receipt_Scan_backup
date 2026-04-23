import 'package:dio/dio.dart';
import '../core/api_client.dart';

class BasketService {
  final Dio _api = ApiClient.instance;

  Future<Map<String, dynamic>?> getBasketStatus() async {
    try {
      final response = await _api.get('/basket/status');
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      print('Get basket status error: $e');
      return null;
    }
  }

  Future<bool> updateBasketPeriod(String? start, String? end) async {
    try {
      final response = await _api.patch('/basket/period', data: {
        'basketStart': start,
        'basketEnd': end,
      });
      return response.statusCode == 200;
    } catch (e) {
      print('Update basket period error: $e');
      return false;
    }
  }

  Future<List<dynamic>?> getBasketItems() async {
    try {
      final response = await _api.get('/basket/items');
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      print('Get basket items error: $e');
      return null;
    }
  }

  Future<List<dynamic>?> getBasketAnalysis() async {
    try {
      final response = await _api.get('/basket/analysis');
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      print('Get basket analysis error: $e');
      return null;
    }
  }
}
