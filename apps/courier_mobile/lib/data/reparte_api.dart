import 'dart:convert';
import 'dart:io';

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class ReparteApi {
  ReparteApi()
      : baseUrl = const String.fromEnvironment(
          'ESHOK_API_URL',
          defaultValue: 'http://10.0.2.2:8000/api/v1',
        );

  final String baseUrl;
  final HttpClient _client = HttpClient();

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
    String? token,
  }) async {
    final uri = Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}$path');
    final request = await _client.openUrl(method, uri);
    request.headers.contentType = ContentType.json;
    if (token != null) {
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    }
    if (body case final requestBody?) {
      request.write(jsonEncode(requestBody));
    }
    final response = await request.close();
    final responseBody = await utf8.decoder.bind(response).join();
    final decoded = responseBody.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(responseBody) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = decoded['detail'];
      throw ApiException(detail is String ? detail : 'No se pudo completar la solicitud.');
    }
    return decoded;
  }

  Future<Map<String, dynamic>> register({
    required String phone,
    required String name,
    required String password,
    String? vehicleType,
  }) {
    return _request(
      'POST',
      '/auth/register',
      body: {
        'phone_e164': phone,
        'display_name': name,
        'password': password,
        if (vehicleType != null) 'vehicle_type': vehicleType,
      },
    );
  }

  Future<Map<String, dynamic>> login({
    required String phone,
    required String password,
  }) {
    return _request(
      'POST',
      '/auth/login',
      body: {'phone_e164': phone, 'password': password},
    );
  }

  Future<Map<String, dynamic>> courierProfile(String token) {
    return _request('GET', '/couriers/me', token: token);
  }

  Future<Map<String, dynamic>> submitProfile(String token) {
    return _request('POST', '/couriers/me/submit', token: token);
  }

  Future<Map<String, dynamic>> updateAvailability(String token, bool available) {
    return _request(
      'PATCH',
      '/couriers/me/availability?available=$available',
      token: token,
    );
  }

  void close() => _client.close(force: true);
}
