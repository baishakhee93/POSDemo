import '../api_client.dart';

class FileService {
  final ApiClient _client = ApiClient.instance;

  Future<dynamic> uploadSingleFile(Map<String, dynamic> data) async =>
      await _client.post('/files/upload', body: data);
  Future<dynamic> bulkUploadFiles(Map<String, dynamic> data) async =>
      await _client.post('/files/bulk-upload', body: data);
  Future<dynamic> downloadFile(String fileId) async =>
      await _client.get('/files/$fileId');
  Future<dynamic> deleteFile(String fileId) async =>
      await _client.delete('/files/$fileId');
}
