// Presigned storage PUTs are self-authenticating: only the API proxy upload
// route receives the session bearer token.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lokalaku/data/photo_repository.dart';
import 'package:lokalaku/services/http_api_client.dart';
import 'package:lokalaku/services/rust_api_client.dart';

void main() {
  group('RustApiClient.putBytes', () {
    test('presigned storage PUT omits the session bearer token', () async {
      late http.Request captured;
      final api = RustApiClient(
        baseUrl: 'https://api.test/api/v1',
        token: () => 'session-token',
        client: MockClient((request) async {
          captured = request;
          return http.Response('', 200);
        }),
      );
      await api.putBytes('https://s3.test/photos/biz/p/original?X-Amz-Signature=x', [1, 2, 3]);
      expect(captured.method, 'PUT');
      expect(captured.headers['content-type'], 'image/jpeg');
      expect(captured.headers.containsKey('authorization'), isFalse);
      expect(captured.bodyBytes, [1, 2, 3]);
    });

    test('API proxy PUT sends auth and the requested content type', () async {
      late http.Request captured;
      final api = RustApiClient(
        baseUrl: 'https://api.test/api/v1',
        token: () => 'session-token',
        client: MockClient((request) async {
          captured = request;
          return http.Response('', 200);
        }),
      );
      await api.putBytes(
        'https://api.test/api/v1/photos/p1/original',
        [4, 5],
        withAuth: true,
        contentType: 'image/png',
      );
      expect(captured.headers['authorization'], 'Bearer session-token');
      expect(captured.headers['content-type'], 'image/png');
      expect(captured.bodyBytes, [4, 5]);
    });

    test('non-2xx responses throw ApiException with the status code', () async {
      final api = RustApiClient(
        baseUrl: 'https://api.test/api/v1',
        client: MockClient((_) async => http.Response('denied', 403)),
      );
      await expectLater(
        api.putBytes('https://api.test/api/v1/photos/p1/original', [1]),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403)),
      );
    });
  });

  group('RustPhotoRepository', () {
    test('uses the API proxy token only when beginUpload says so', () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path.endsWith('/photo-upload')) {
          return http.Response(
            '{"photo_id":"p1","storage_key":"biz/p1/original",'
            '"token":"s3","upload_url":"https://s3.test/biz/p1/original",'
            '"upload_via_api":true}',
            201,
          );
        }
        return http.Response('{}', 200);
      });
      final repo = RustPhotoRepository(
        RustApiClient(
          baseUrl: 'https://api.test/api/v1',
          token: () => 'session-token',
          client: client,
        ),
      );
      final ticket = await repo.beginUpload(businessId: 'biz');
      expect(ticket.uploadViaApi, isTrue);
      await repo.putOriginal(ticket, Uint8List.fromList([1]));
      final put = requests.last;
      expect(put.headers['authorization'], 'Bearer session-token');
    });

    test('rejects an empty payload before creating/uploading anything', () async {
      var called = false;
      final repo = RustPhotoRepository(
        RustApiClient(
          baseUrl: 'https://api.test/api/v1',
          client: MockClient((_) async {
            called = true;
            return http.Response('', 200);
          }),
        ),
      );
      await expectLater(
        repo.putOriginal(
          const PhotoUploadTicket(
            photoId: 'p1',
            storageKey: 'biz/p1/original',
            token: 's3',
            uploadUrl: 'https://s3.test/biz/p1/original',
          ),
          Uint8List(0),
        ),
        throwsStateError,
      );
      expect(called, isFalse);
    });

    test('rejects non-HTTP upload URLs instead of attempting a PUT', () async {
      var called = false;
      final repo = RustPhotoRepository(
        RustApiClient(
          baseUrl: 'https://api.test/api/v1',
          token: () => 'session-token',
          client: MockClient((_) async {
            called = true;
            return http.Response('', 200);
          }),
        ),
      );
      await expectLater(
        repo.putOriginal(
          const PhotoUploadTicket(
            photoId: 'p1',
            storageKey: 'biz/p1/original',
            token: 's3',
            uploadUrl: 'memory://photos/biz/p1/original',
          ),
          Uint8List.fromList([1]),
        ),
        throwsStateError,
      );
      expect(called, isFalse);
    });
  });
}
