import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:http_parser/http_parser.dart';

import '../models/selected_image.dart';
import '../models/models.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.status});

  final String message;

  final int? status;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({String? baseUrl}) : baseUrl = _resolveBaseUrl(baseUrl);

  static String _resolveBaseUrl(String? baseUrl) {
    final configured =
        baseUrl ??
        const String.fromEnvironment('API_BASE_URL', defaultValue: '').trim();
    final trimmed = configured.trim().replaceFirst(RegExp(r'/+$'), '');
    return trimmed.isNotEmpty
        ? trimmed
        : kIsWeb
        ? 'http://127.0.0.1:8000'
        : defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8000'
        : 'http://127.0.0.1:8000';
  }

  final String baseUrl;

  String? token;

  Uri _uri(String path) =>
      Uri.parse('$baseUrl/${path.replaceFirst(RegExp(r'^/+'), '')}');

  Map<String, String> _headers({bool json = true}) {
    final headers = <String, String>{};

    if (json) headers['Content-Type'] = 'application/json';

    if (token != null && token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }

  dynamic _decode(http.Response response) {
    dynamic body;

    if (response.body.isNotEmpty) {
      try {
        body = jsonDecode(response.body);
      } catch (_) {
        body = response.body;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    var message = 'Request failed (${response.statusCode})';

    if (body is Map && body['detail'] != null) {
      message = body['detail'].toString();
    }

    throw ApiException(message, status: response.statusCode);
  }

  Future<dynamic> get(String path) async {
    final response = await http.get(_uri(path), headers: _headers(json: false));

    return _decode(response);
  }

  Future<dynamic> post(String path, Map<String, dynamic> payload) async {
    final response = await http.post(
      _uri(path),

      headers: _headers(),

      body: jsonEncode(payload),
    );

    return _decode(response);
  }

  Future<dynamic> put(String path, Map<String, dynamic> payload) async {
    final response = await http.put(
      _uri(path),

      headers: _headers(),

      body: jsonEncode(payload),
    );

    return _decode(response);
  }

  Future<Map<String, dynamic>> login(String username, String password) async {
    return Map<String, dynamic>.from(
      await post('/api/auth/login', {
        'username': username,

        'password': password,
      }) as Map,
    );
  }

  Future<void> requestPasswordReset(String email) async {
    await post('/api/auth/forgot-password', {'email': email});
  }

  Future<void> resetPassword(String token, String newPassword) async {
    await post('/api/auth/reset-password', {
      'token': token,
      'new_password': newPassword,
    });
  }

  Future<Map<String, dynamic>> register(Map<String, dynamic> payload) async {
    return Map<String, dynamic>.from(
      await post('/api/auth/register', payload) as Map,
    );
  }

  Future<AppUser> me() async {
    return AppUser.fromJson(
      Map<String, dynamic>.from(await get('/api/auth/me') as Map),
    );
  }

  Future<AppUser> updateProfile(Map<String, dynamic> payload) async {
    final body = Map<String, dynamic>.from(
      await put('/api/auth/profile', payload) as Map,
    );

    return AppUser.fromJson(Map<String, dynamic>.from(body['user'] as Map));
  }

  Future<void> changePassword(String current, String next) async {
    await post('/api/auth/change-password', {
      'current_password': current,

      'new_password': next,
    });
  }

  Future<List<PestInfo>> pests() async {
    final body = await get('/api/pests');

    return (body as List)
        .whereType<Map>()
        .map((e) => PestInfo.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<TipInfo>> tips() async {
    final body = await get('/api/tips');

    return (body as List)
        .whereType<Map>()
        .map((e) => TipInfo.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<AlertInfo>> alerts() async {
    final body = await get('/api/alerts');

    return (body as List)
        .whereType<Map>()
        .map((e) => AlertInfo.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<CommunityPost>> community() async {
    final body = await get('/api/community');

    return (body as List)
        .whereType<Map>()
        .map((e) => CommunityPost.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<CommunityPost> createPost(
    String title,
    String content,
    String category, {
    SelectedImage? image,
  }) async {
    if (image == null) {
      final body = await post('/api/community', {
        'title': title,
        'content': content,
        'category': category,
      });
      return CommunityPost.fromJson(Map<String, dynamic>.from(body as Map));
    }

    final request = http.MultipartRequest('POST', _uri('/api/community'))
      ..fields['title'] = title
      ..fields['content'] = content
      ..fields['category'] = category;
    if (token != null && token!.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    final bytes = image.bytes;
    if (bytes.isEmpty) {
      throw ApiException('Could not read the selected image.');
    }
    if (bytes.length > 5 * 1024 * 1024) {
      throw ApiException('Images must be 5 MB or smaller.');
    }
    final mime = switch (image.extension?.toLowerCase()) {
      'jpg' || 'jpeg' => 'jpeg',
      'png' => 'png',
      'webp' => 'webp',
      _ => throw ApiException('Choose a JPG, JPEG, PNG, or WEBP image.'),
    };
    request.files.add(
      http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: image.name,
        contentType: MediaType('image', mime),
      ),
    );

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    final body = _decode(response);
    return CommunityPost.fromJson(Map<String, dynamic>.from(body as Map));
  }

  Future<CommunityPost> updatePost(
    int id,
    String title,
    String content,
    String category, {
    SelectedImage? image,
  }) async {
    final path = '/api/community/$id';
    if (image == null) {
      final body = await put(path, {
        'title': title,
        'content': content,
        'category': category,
      });
      return CommunityPost.fromJson(Map<String, dynamic>.from(body as Map));
    }

    final request = http.MultipartRequest('PUT', _uri(path))
      ..fields['title'] = title
      ..fields['content'] = content
      ..fields['category'] = category;
    if (token != null && token!.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    final bytes = image.bytes;
    if (bytes.isEmpty) {
      throw ApiException('Could not read the selected image.');
    }
    if (bytes.length > 5 * 1024 * 1024) {
      throw ApiException('Images must be 5 MB or smaller.');
    }
    final mime = switch (image.extension?.toLowerCase()) {
      'jpg' || 'jpeg' => 'jpeg',
      'png' => 'png',
      'webp' => 'webp',
      _ => throw ApiException('Choose a JPG, JPEG, PNG, or WEBP image.'),
    };
    request.files.add(
      http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: image.name,
        contentType: MediaType('image', mime),
      ),
    );

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    final body = _decode(response);
    return CommunityPost.fromJson(Map<String, dynamic>.from(body as Map));
  }

  Future<void> deletePost(int id) async {
    final response = await http.delete(
      _uri('/api/community/$id'),
      headers: _headers(json: false),
    );
    _decode(response);
  }

  Future<List<IdentificationRecord>> history() async {
    final body = await get('/api/history');

    return (body as List)
        .whereType<Map>()
        .map((e) => IdentificationRecord.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<DashboardData> dashboard() async {
    return DashboardData.fromJson(
      Map<String, dynamic>.from(await get('/api/dashboard') as Map),
    );
  }

  Future<Map<String, dynamic>> adminStats() async {
    return Map<String, dynamic>.from(await get('/api/admin/stats') as Map);
  }

  Future<Map<String, dynamic>> adminUsers({
    int page = 1,
    int pageSize = 20,
    String search = '',
    String userType = 'all',
    String sort = 'newest',
  }) async {
    final uri = _uri('/api/admin/users').replace(
      queryParameters: {
        'page': '$page',
        'page_size': '$pageSize',
        'search': search,
        'user_type': userType,
        'sort': sort,
      },
    );
    final response = await http.get(uri, headers: _headers(json: false));
    return Map<String, dynamic>.from(_decode(response) as Map);
  }

  Future<Map<String, dynamic>> adminUserDetails(int id) async {
    return Map<String, dynamic>.from(await get('/api/admin/users/$id') as Map);
  }

  String resolveUrl(String? path) {
    if (path == null || path.isEmpty) return '';

    if (path.startsWith('http')) return path;

    return '$baseUrl$path';
  }

  Future<IdentifyResult> identify(SelectedImage file) async {
    if (file.bytes.isEmpty) {
      throw ApiException('Could not read the selected image');
    }

    if (file.bytes.length > 5 * 1024 * 1024) {
      throw ApiException('Image must be 5 MB or smaller');
    }

    final name = file.name.toLowerCase();

    var mime = 'jpeg';

    if (name.endsWith('.png')) mime = 'png';

    if (name.endsWith('.webp')) mime = 'webp';

    final request = http.MultipartRequest('POST', _uri('/api/identify'));

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.files.add(
      http.MultipartFile.fromBytes(
        'image',

        file.bytes,

        filename: file.name,

        contentType: MediaType('image', mime),
      ),
    );

    final streamed = await request.send();

    final response = await http.Response.fromStream(streamed);

    final body = _decode(response);

    return IdentifyResult.fromJson(Map<String, dynamic>.from(body as Map));
  }

  Future<AppUser> uploadPhoto(SelectedImage file) async {
    if (file.bytes.isEmpty) {
      throw ApiException('Could not read the selected image');
    }

    final name = file.name.toLowerCase();

    var mime = 'jpeg';

    if (name.endsWith('.png')) mime = 'png';

    if (name.endsWith('.webp')) mime = 'webp';

    final request = http.MultipartRequest('POST', _uri('/api/auth/photo'));

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.files.add(
      http.MultipartFile.fromBytes(
        'image',

        file.bytes,

        filename: file.name,

        contentType: MediaType('image', mime),
      ),
    );

    final streamed = await request.send();

    final response = await http.Response.fromStream(streamed);

    final body = Map<String, dynamic>.from(_decode(response) as Map);

    return AppUser.fromJson(Map<String, dynamic>.from(body['user'] as Map));
  }

  Future<Map<String, dynamic>?> publicAlert() async {
    final body = await get('/api/public/alerts');

    return body is Map ? Map<String, dynamic>.from(body) : null;
  }

  Future<Map<String, dynamic>> publicStats() async {
    return Map<String, dynamic>.from(await get('/api/public/stats') as Map);
  }

  Future<Map<String, dynamic>> profileStats() async {
    return Map<String, dynamic>.from(await get('/api/dashboard/stats') as Map);
  }

  Future<Map<String, dynamic>> notificationPreferences() async {
    return Map<String, dynamic>.from(
      await get('/api/notifications/preferences') as Map,
    );
  }

  Future<Map<String, dynamic>> updateNotificationPreferences(
    Map<String, dynamic> preferences,
  ) async {
    return Map<String, dynamic>.from(
      await put('/api/notifications/preferences', preferences) as Map,
    );
  }

  Future<void> deleteHistory(int id) async {
    final response = await http.delete(
      _uri('/api/history/$id'),
      headers: _headers(json: false),
    );
    _decode(response);
  }
}
