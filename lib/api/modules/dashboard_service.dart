import '../api_client.dart';

class DashboardService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> dashboardSummary() async =>
      await _client.get('/dashboard/summary');
  Future<dynamic> salesOverview() async =>
      await _client.get('/dashboard/sales');
  Future<dynamic> revenueOverview() async =>
      await _client.get('/dashboard/revenue');
  Future<dynamic> topProducts() async =>
      await _client.get('/dashboard/top-products');
  Future<dynamic> stockAlerts() async =>
      await _client.get('/dashboard/stock-alerts');
  Future<dynamic> storePerformance() async =>
      await _client.get('/dashboard/store-performance');
  Future<dynamic> cashierPerformance() async =>
      await _client.get('/dashboard/cashiers');
  Future<dynamic> recentTransactions() async =>
      await _client.get('/dashboard/recent-transactions');
}
