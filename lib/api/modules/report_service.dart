import '../api_client.dart';

class ReportService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> dailySales({
    String? storeId,
    String? from,
    String? to,
  }) async =>
      await _client.get(
        '/reports/daily-sales',
        queryParams: {
          if (storeId != null) 'storeId': storeId,
          if (from != null) 'from': from,
          if (to != null) 'to': to,
        },
      );
  Future<dynamic> weeklySales() async =>
      await _client.get('/reports/weekly-sales');
  Future<dynamic> monthlySales() async =>
      await _client.get('/reports/monthly-sales');
  Future<dynamic> annualSales() async =>
      await _client.get('/reports/annual-sales');
  Future<dynamic> productSalesReport() async =>
      await _client.get('/reports/product-sales');
  Future<dynamic> categorySalesReport() async =>
      await _client.get('/reports/category-sales');
  Future<dynamic> storeSalesReport() async =>
      await _client.get('/reports/store-sales');
  Future<dynamic> cashierSalesReport() async =>
      await _client.get('/reports/cashier-sales');
  Future<dynamic> inventoryReport() async =>
      await _client.get('/reports/inventory');
  Future<dynamic> stockMovementsReport() async =>
      await _client.get('/reports/stock-movements');
  Future<dynamic> purchasesReport() async =>
      await _client.get('/reports/purchases');
  Future<dynamic> profitLossReport() async =>
      await _client.get('/reports/profit-loss');
  Future<dynamic> taxReport() async => await _client.get('/reports/tax');
  Future<dynamic> expensesReport() async =>
      await _client.get('/reports/expenses');
  Future<dynamic> paymentsReport() async =>
      await _client.get('/reports/payments');
  Future<dynamic> returnsReport() async =>
      await _client.get('/reports/returns');
  Future<dynamic> exportSalesCsv() async =>
      await _client.get('/reports/export');
  Future<dynamic> dailySummary() async =>
      await _client.get('/reports/daily-summary');
  Future<dynamic> lowStockReport() async =>
      await _client.get('/reports/low-stock');
}
