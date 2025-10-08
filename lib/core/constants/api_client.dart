import 'dart:convert';
import 'package:http/http.dart' as http;
import '../error/exceptions.dart';
import '../../features/services/secure_storage.dart';

class ApiClient {
  final http.Client httpClient;
  final SecureStorage secureStorage;
  final String baseUrl;

  ApiClient({
    required this.httpClient,
    required this.secureStorage,
    required this.baseUrl,
  });

  Future<Map<String, String>> _getHeaders() async {
    final token = await secureStorage.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> get(String endpoint) async {
    final headers = await _getHeaders();
    try {
      final response = await httpClient.get(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
      );
      return _processResponse(response);
    } catch (e) {
      print('Error en GET $endpoint: $e');
      rethrow;
    }
  }

  Future<dynamic> post(String endpoint, {dynamic body}) async {
    final headers = await _getHeaders();
    try {
      print('POST Request to: $baseUrl$endpoint');
      print('Headers: $headers');
      print('Body: $body');
      
      final response = await httpClient.post(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
        body: body != null ? json.encode(body) : null,
      );
      
      print('Response Status: ${response.statusCode}');
      print('Response Body: ${response.body}');
      
      return _processResponse(response);
    } catch (e) {
      print('Error en POST $endpoint: $e');
      rethrow;
    }
  }

  Future<dynamic> put(String endpoint, {dynamic body}) async {
    final headers = await _getHeaders();
    try {
      final response = await httpClient.put(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
        body: body != null ? json.encode(body) : null,
      );
      return _processResponse(response);
    } catch (e) {
      print('Error en PUT $endpoint: $e');
      rethrow;
    }
  }

  Future<dynamic> delete(String endpoint) async {
    final headers = await _getHeaders();
    try {
      final response = await httpClient.delete(
        Uri.parse('$baseUrl$endpoint'),
        headers: headers,
      );
      return _processResponse(response);
    } catch (e) {
      print('Error en DELETE $endpoint: $e');
      rethrow;
    }
  }

  dynamic _processResponse(http.Response response) {
    try {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (response.body.isEmpty) return {};
        return json.decode(response.body);
      } else if (response.statusCode == 401) {
        throw UnauthorizedException();
      } else {
        // Intentar decodificar el cuerpo como JSON
        String errorMessage = 'Error desconocido';
        
        try {
          if (response.body.isNotEmpty) {
            final errorBody = json.decode(response.body);
            errorMessage = errorBody['message'] ?? 
                          errorBody['error'] ?? 
                          errorBody.toString() ?? 
                          'Error en el servidor';
          }
        } catch (e) {
          // Si no es JSON válido, usar el body como está
          errorMessage = response.body.isNotEmpty 
              ? response.body 
              : 'Error ${response.statusCode}';
        }
        
        print('Error HTTP ${response.statusCode}: $errorMessage');
        throw ServerException(
          message: errorMessage,
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      print('Error procesando respuesta: $e');
      rethrow;
    }
  }

  Future<dynamic> multipartPost(
      String endpoint, {
        required Map<String, String> fields,
        required Map<String, String> files,
      }) async {
    final headers = await _getHeaders();
    headers.remove('Content-Type');

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl$endpoint'),
      );
      request.headers.addAll(headers);
      request.fields.addAll(fields);

      for (var entry in files.entries) {
        final file = await http.MultipartFile.fromPath(entry.key, entry.value);
        request.files.add(file);
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return _processResponse(response);
    } catch (e) {
      print('Error en multipart POST $endpoint: $e');
      rethrow;
    }
  }
}