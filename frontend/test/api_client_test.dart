import 'dart:convert';

import 'package:agriassist/models/selected_image.dart';
import 'package:agriassist/services/api_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('Android defaults to the emulator host while allowing overrides', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    expect(ApiClient().baseUrl, 'http://10.0.2.2:8000');
    expect(
      ApiClient(baseUrl: ' https://api.example.test/// ').baseUrl,
      'https://api.example.test',
    );
  });

  test('multipart community posts send the actual bearer token', () async {
    final api = ApiClient(baseUrl: 'https://api.example.test///')
      ..token = 'session-token';
    final requests = <http.BaseRequest>[];
    final response = {
      'id': 42,
      'title': 'Rice field question',
      'content': 'How can I identify this pest?',
      'category': 'Questions',
      'created_at': '2026-11-25T00:00:00',
    };

    await http.runWithClient(
      () => api.createPost(
        'Rice field question',
        'How can I identify this pest?',
        'Questions',
        image: SelectedImage(
          name: 'field.jpg',
          bytes: Uint8List.fromList([1, 2, 3]),
        ),
      ),
      () => MockClient((request) async {
        requests.add(request);
        return http.Response(jsonEncode(response), 200);
      }),
    );

    expect(requests, hasLength(1));
    expect(
      requests.single.url.toString(),
      'https://api.example.test/api/community',
    );
    expect(requests.single.headers['Authorization'], 'Bearer session-token');
  });

  test(
    'community updates and deletes use owner-authenticated endpoints',
    () async {
      final api = ApiClient(baseUrl: 'https://api.example.test')
        ..token = 'session-token';
      final requests = <http.BaseRequest>[];
      final response = {
        'id': 42,
        'title': 'Updated rice field question',
        'content': 'Updated content',
        'category': 'Questions',
        'is_owner': true,
      };

      await http.runWithClient(
        () async {
          await api.updatePost(
            42,
            'Updated rice field question',
            'Updated content',
            'Questions',
          );
          await api.deletePost(42);
        },
        () => MockClient((request) async {
          requests.add(request);
          return request.method == 'DELETE'
              ? http.Response('', 204)
              : http.Response(jsonEncode(response), 200);
        }),
      );

      expect(requests.map((request) => request.method), ['PUT', 'DELETE']);
      expect(requests.map((request) => request.url.path), [
        '/api/community/42',
        '/api/community/42',
      ]);
      expect(
        requests.every(
          (request) =>
              request.headers['Authorization'] == 'Bearer session-token',
        ),
        isTrue,
      );
    },
  );

  test('history deletion uses the identification id and preserves auth', () async {
    final api = ApiClient(baseUrl: 'https://api.example.test')
      ..token = 'session-token';
    final requests = <http.BaseRequest>[];

    await http.runWithClient(
      () => api.deleteHistory(41),
      () => MockClient((request) async {
        requests.add(request);
        return http.Response('', 204);
      }),
    );

    expect(requests, hasLength(1));
    expect(requests.single.method, 'DELETE');
    expect(requests.single.url.path, '/api/history/41');
    expect(requests.single.headers['Authorization'], 'Bearer session-token');
  });

  test('history deletion surfaces authorization and missing-record errors', () async {
    final api = ApiClient(baseUrl: 'https://api.example.test')
      ..token = 'session-token';

    for (final status in [401, 403, 404]) {
      await expectLater(
        http.runWithClient(
          () => api.deleteHistory(41),
          () => MockClient((_) async => http.Response('{"detail":"denied"}', status)),
        ),
        throwsA(
          isA<ApiException>()
              .having((error) => error.status, 'status', status)
              .having((error) => error.message, 'message', 'denied'),
        ),
      );
    }
  });
}
