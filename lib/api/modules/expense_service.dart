import '../api_client.dart';

class ExpenseService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listExpenses() async => await _client.get('/expenses');
  Future<dynamic> addExpense(Map<String, dynamic> data) async =>
      await _client.post('/expenses', body: data);
  Future<dynamic> updateExpense(
    String expenseId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/expenses/$expenseId', body: data);
  Future<dynamic> deleteExpense(String expenseId) async =>
      await _client.delete('/expenses/$expenseId');
  Future<dynamic> expenseCategories() async =>
      await _client.get('/expense-categories');
  Future<dynamic> approveExpense(String expenseId) async =>
      await _client.post('/expenses/$expenseId/approve');
}
