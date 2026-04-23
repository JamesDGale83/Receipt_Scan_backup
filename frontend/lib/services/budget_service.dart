import 'package:dio/dio.dart';
import '../core/api_client.dart';

class BudgetService {
  final Dio _api = ApiClient.instance;

  Future<Map<String, dynamic>?> getBudgetSummary() async {
    try {
      final response = await _api.get('/budgets/active');
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      print('Get budget summary error: $e');
      return null;
    }
  }

  Future<bool> setBudgetLimit(double limit) async {
    try {
      final response = await _api.put(
        '/budgets/limit',
        data: {'budgetLimit': limit},
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Set budget limit error: $e');
      return false;
    }
  }

  Future<bool> updateBudgetPeriod(String startDate, String endDate) async {
    try {
      final response = await _api.patch(
        '/budgets/period',
        data: {'budgetStart': startDate, 'budgetEnd': endDate},
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Update budget period error: $e');
      return false;
    }
  }
}
