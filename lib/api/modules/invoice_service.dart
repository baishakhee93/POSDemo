import '../api_client.dart';

class InvoiceService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> listInvoices() async => await _client.get('/invoices');
  Future<dynamic> generateInvoice(Map<String, dynamic> data) async =>
      await _client.post('/invoices', body: data);
  Future<dynamic> getInvoiceDetails(String invoiceId) async =>
      await _client.get('/invoices/$invoiceId');
  Future<dynamic> downloadInvoicePdf(String invoiceId) async =>
      await _client.get('/invoices/$invoiceId/pdf');
  Future<dynamic> printableReceipt(String invoiceId) async =>
      await _client.get('/invoices/$invoiceId/receipt');
  Future<dynamic> emailInvoice(String invoiceId, String email) async =>
      await _client.post('/invoices/$invoiceId/email', body: {'email': email});
  Future<dynamic> creditNotes(String invoiceId) async =>
      await _client.get('/invoices/$invoiceId/credit-notes');
  Future<dynamic> listTemplates() async =>
      await _client.get('/invoice-templates');
  Future<dynamic> updateTemplate(
    String templateId,
    Map<String, dynamic> data,
  ) async =>
      await _client.put('/invoice-templates/$templateId', body: data);
}
