import 'dart:convert';
import 'dart:io';

class SosApiService {
  static const String baseUrl = 'http://192.168.1.11:8000';

  static Future<bool> sendSOS({
    double? latitude,
    double? longitude,
    String message = 'Manual SOS emergency',
  }) async {
    final client = HttpClient();

    try {
      final request = await client.postUrl(
        Uri.parse('$baseUrl/api/incidents/sos'),
      );

      request.headers.contentType = ContentType.json;

      request.add(utf8.encode(jsonEncode({
        'latitude': latitude,
        'longitude': longitude,
        'message': message,
        'reporter_role': 'rider',
      })));

      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      print('SOS Response: $body');

      return response.statusCode == 200;
    } catch (e) {
      print('SOS Error: $e');
      return false;
    } finally {
      client.close();
    }
  }
}