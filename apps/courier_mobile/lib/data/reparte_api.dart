// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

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

  Uri _uri(String path) =>
      Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}$path');

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
    String? token,
  }) async {
    final request = await _client.openUrl(method, _uri(path));
    request.headers.contentType = ContentType.json;
    if (token != null) {
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    }
    if (body != null) {
      request.write(jsonEncode(body));
    }
    final response = await request.close();
    final responseBody = await utf8.decoder.bind(response).join();
    final decoded = responseBody.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(responseBody) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = decoded['detail'];
      throw ApiException(
        detail is String ? detail : detail is Map<String, dynamic> ? (detail['message'] as String? ?? 'Revisa los campos y documentos obligatorios.') : 'No se pudo completar la solicitud.',
        statusCode: response.statusCode,
      );
    }
    return decoded;
  }

  Future<List<Map<String, dynamic>>> _requestList(
    String path,
    String token,
  ) async {
    final request = await _client.getUrl(_uri(path));
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    final response = await request.close();
    final body = await utf8.decoder.bind(response).join();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const ApiException('No se pudieron cargar tus entregas.');
    }
    return (jsonDecode(body) as List<dynamic>)
        .cast<Map<String, dynamic>>();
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
        'vehicle_type': vehicleType,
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

  Future<Map<String, dynamic>> currentUser(String token) {
    return _request('GET', '/auth/me', token: token);
  }

  Future<Map<String, dynamic>> courierProfile(String token) {
    return _request('GET', '/couriers/me', token: token);
  }


  Future<Map<String, dynamic>> updateCourierProfile(String token, Map<String, Object?> fields) =>
      _request('PATCH', '/couriers/me', token: token, body: fields);

  Future<List<Map<String, dynamic>>> courierDocuments(String token) async {
    final request = await _client.getUrl(_uri('/couriers/me/documents'));
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    final response = await request.close();
    final body = await utf8.decoder.bind(response).join();
    if (response.statusCode < 200 || response.statusCode >= 300) throw const ApiException('No se pudieron cargar tus documentos.');
    return (jsonDecode(body) as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> uploadCourierDocument({required String token, required String documentType, required String filename, required List<int> bytes, required String mimeType}) async {
    final boundary = 'eshok-' + DateTime.now().microsecondsSinceEpoch.toString();
    final request = await _client.postUrl(_uri('/couriers/me/documents'));
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    request.headers.contentType = ContentType('multipart', 'form-data', parameters: {'boundary': boundary});
    final body = BytesBuilder();
    void field(String name, String value) {
      body.add(utf8.encode('--' + boundary + '\r\nContent-Disposition: form-data; name="' + name + '"\r\n\r\n' + value + '\r\n'));
    }
    field('document_type', documentType);
    body.add(utf8.encode('--' + boundary + '\r\nContent-Disposition: form-data; name="file"; filename="' + filename + '"\r\nContent-Type: ' + mimeType + '\r\n\r\n'));
    body.add(bytes);
    body.add(utf8.encode('\r\n--' + boundary + '--\r\n'));
    request.add(body.takeBytes());
    final response = await request.close();
    final responseBody = await utf8.decoder.bind(response).join();
    final decoded = responseBody.isEmpty ? <String,dynamic>{} : jsonDecode(responseBody) as Map<String,dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = decoded['detail'];
      throw ApiException(detail is String ? detail : detail is Map<String, dynamic> ? (detail['message'] as String? ?? 'Revisa el documento e inténtalo de nuevo.') : 'No se pudo subir el documento.', statusCode: response.statusCode);
    }
    return decoded;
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

  Future<List<Map<String, dynamic>>> availableDeliveries(String token) {
    return _requestList('/couriers/me/deliveries/available', token);
  }

  Future<List<Map<String, dynamic>>> myDeliveries(String token) {
    return _requestList('/couriers/me/deliveries', token);
  }

  Future<Map<String, dynamic>> acceptDelivery(String token, String orderId) {
    return _request(
      'POST',
      '/couriers/me/deliveries/$orderId/accept',
      token: token,
    );
  }

  Future<Map<String, dynamic>> updateDeliveryStatus(
    String token,
    String assignmentId,
    String status,
  ) {
    return _request(
      'PATCH',
      '/couriers/me/deliveries/$assignmentId/status',
      token: token,
      body: {'status': status},
    );
  }

  Future<void> reportDeliveryIncident(
    String token,
    String assignmentId,
    String reason, {
    String? note,
  }) async {
    await _request(
      'POST',
      '/couriers/me/deliveries/$assignmentId/incident',
      token: token,
      body: {'reason': reason, 'note': note},
    );
  }


  Future<List<Map<String, dynamic>>> adminCouriers(String token, {String status = 'submitted', String? search}) {
    final query = <String, String>{'status': status, if (search != null && search.trim().isNotEmpty) 'search': search.trim()};
    return _requestList('/admin/couriers?'+Uri(queryParameters: query).query, token);
  }

  Future<List<Map<String, dynamic>>> adminCourierAudit(String token, String profileId) =>
      _requestList('/admin/couriers/$profileId/audit', token);

  Future<Map<String, dynamic>> uploadDeliveryProof({
    required String token,
    required String assignmentId,
    required String filename,
    required List<int> bytes,
    required String mimeType,
  }) async {
    final boundary = 'eshok-proof-'+DateTime.now().microsecondsSinceEpoch.toString();
    final request = await _client.postUrl(_uri('/couriers/me/deliveries/$assignmentId/proof'));
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    request.headers.contentType = ContentType('multipart','form-data',parameters:{'boundary':boundary});
    final body = BytesBuilder();
    body.add(utf8.encode('--$boundary\\r\\nContent-Disposition: form-data; name="file"; filename="$filename"\\r\\nContent-Type: $mimeType\\r\\n\\r\\n'));
    body.add(bytes);
    body.add(utf8.encode('\\r\\n--$boundary--\\r\\n'));
    request.add(body.takeBytes());
    final response = await request.close();
    final raw = await utf8.decoder.bind(response).join();
    final decoded = raw.isEmpty ? <String,dynamic>{} : jsonDecode(raw) as Map<String,dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = decoded['detail'];
      throw ApiException(detail is String ? detail : 'No se pudo subir la evidencia.', statusCode: response.statusCode);
    }
    return decoded;
  }

  Future<List<Map<String, dynamic>>> adminCourierDocuments(String token, String profileId) =>
      _requestList('/admin/couriers/$profileId/documents', token);

  Future<Uint8List> adminCourierDocumentFile(String token, String documentId) async {
    final request = await _client.getUrl(
      _uri('/admin/courier-documents/$documentId/file'),
    );
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    final response = await request.close();
    final bytes = await response.fold<BytesBuilder>(
      BytesBuilder(),
      (builder, chunk) => builder..add(chunk),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'No se pudo abrir el documento.',
        statusCode: response.statusCode,
      );
    }
    return bytes.takeBytes();
  }

  Future<Map<String, dynamic>> reviewCourierDocument({
    required String token,
    required String documentId,
    required String status,
    String? note,
  }) =>
      _request(
        'PATCH',
        '/admin/courier-documents/$documentId/review',
        token: token,
        body: {'status': status, 'reviewer_note': note},
      );

  Future<Map<String, dynamic>> reviewCourier({
    required String token,
    required String profileId,
    required String status,
    String? note,
  }) =>
      _request(
        'PATCH',
        '/admin/couriers/$profileId/review',
        token: token,
        body: {'status': status, 'reviewer_note': note},
      );

  void close() => _client.close(force: true);
}
