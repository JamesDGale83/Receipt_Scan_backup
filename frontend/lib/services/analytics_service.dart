import 'package:dio/dio.dart';
import '../core/api_client.dart';

class AnalyticsService {
  final Dio _api = ApiClient.instance;

  Future<List<dynamic>?> getExpensesOverTime(String startDate, String endDate) async {
    try {
      final response = await _api.get(
        '/analytics/expenses-over-time',
        queryParameters: {'start_date': startDate, 'end_date': endDate},
      );
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      print('Get expenses over time error: $e');
      return null;
    }
  }

  Future<List<dynamic>?> getExpensesByCategory(String startDate, String endDate) async {
    try {
      final response = await _api.get(
        '/analytics/expenses-by-category',
        queryParameters: {'start_date': startDate, 'end_date': endDate},
      );
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      print('Get expenses by category error: $e');
      return null;
    }
  }

  Future<List<dynamic>?> getTopSpendingDays(String startDate, String endDate, {int limit = 5}) async {
    try {
      final response = await _api.get(
        '/analytics/top-spending-days',
        queryParameters: {
          'start_date': startDate,
          'end_date': endDate,
          'limit': limit,
        },
      );
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      print('Get top spending days error: $e');
      return null;
    }
  }
  Future<Map<String, dynamic>?> getDashboardInsights() async {
    try {
      final response = await _api.get('/analytics/spending-trends');
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      print('Get dashboard insights error: $e');
      return null;
    }
  }
}
