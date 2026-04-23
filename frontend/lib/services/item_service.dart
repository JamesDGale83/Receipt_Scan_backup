import 'package:dio/dio.dart';
import '../core/api_client.dart';

class ItemService {
  final Dio _api = ApiClient.instance;

  Future<List<dynamic>?> getItemsByPeriod(String startDate, String endDate) async {
    try {
      final response = await _api.get('/items/by-period', queryParameters: {
        'start_date': startDate,
        'end_date': endDate,
      });
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      print('Get items by period error: $e');
      return null;
    }
  }

  Future<List<dynamic>?> getItemsForReceipt(int recId) async {
    try {
      final response = await _api.get('/receipts/$recId');
      if (response.statusCode == 200) {
        return response.data['items'];
      }
      return null;
    } catch (e) {
      print('Get items error: $e');
      return null;
    }
  }

  Future<bool> updateItem(int itemId, Map<String, dynamic> updateData) async {
    try {
      final response = await _api.put('/items/$itemId', data: updateData);
      return response.statusCode == 200;
    } catch (e) {
      print('Update item error: $e');
      return false;
    }
  }

  Future<bool> deleteItem(int itemId) async {
    try {
      final response = await _api.delete('/items/$itemId');
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      print('Delete item error: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> createItem(Map<String, dynamic> itemData) async {
    try {
      final response = await _api.post('/items/', data: itemData);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return response.data;
      }
      return null;
    } catch (e) {
      print('Create item error: $e');
      return null;
    }
  }

  Future<bool> toggleBasket(int itemId, bool inBasket) async {
    try {
      final response = await _api.patch('/items/$itemId/basket', data: {'inBasket': inBasket});
      return response.statusCode == 200;
    } catch (e) {
      print('Toggle basket error: $e');
      return false;
    }
  }
}
