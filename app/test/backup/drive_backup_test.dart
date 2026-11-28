import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:twofold/backup/drive_backup.dart';

void main() {
  Future<Map<String, String>> fakeAuth({required bool interactive}) async => {
    'Authorization': 'Bearer test-token',
  };

  test(
    'upload creates a new file using multi-chunk resumable upload',
    () async {
      final receivedChunks = <int>[];
      final ranges = <String>[];
      var sawCreateSession = false;

      final client = MockClient((req) async {
        if (req.method == 'GET' && req.url.path == '/drive/v3/files') {
          return http.Response(jsonEncode({'files': <Object>[]}), 200);
        }
        if (req.method == 'POST' &&
            req.url.queryParameters['uploadType'] == 'resumable') {
          sawCreateSession = true;
          final meta = jsonDecode(req.body) as Map<String, Object?>;
          expect(meta['parents'], ['appDataFolder']);
          expect(req.headers['X-Upload-Content-Length'], '10');
          return http.Response(
            '',
            200,
            headers: {'location': 'https://upload.example.test/session-1'},
          );
        }
        if (req.method == 'PUT' &&
            req.url.toString() == 'https://upload.example.test/session-1') {
          ranges.add(req.headers['Content-Range']!);
          receivedChunks.addAll(req.bodyBytes);
          final isLast = receivedChunks.length == 10;
          return http.Response('', isLast ? 200 : 308);
        }
        fail('Unexpected request: ${req.method} ${req.url}');
      });

      final drive = DriveBackup(
        client: client,
        authHeadersProvider: fakeAuth,
        chunkSize: 4,
      );
      final payload = Uint8List.fromList([0, 1, 2, 3, 4, 5, 6, 7, 8, 9]);
      await drive.upload(payload);

      expect(sawCreateSession, isTrue);
      expect(ranges, ['bytes 0-3/10', 'bytes 4-7/10', 'bytes 8-9/10']);
      expect(receivedChunks, payload);
    },
  );

  test('upload updates an existing file via resumable PATCH', () async {
    var patchedId = '';
    final uploaded = <int>[];

    final client = MockClient((req) async {
      if (req.method == 'GET' && req.url.path == '/drive/v3/files') {
        return http.Response(
          jsonEncode({
            'files': [
              {'id': 'file-42'},
            ],
          }),
          200,
        );
      }
      if (req.method == 'PATCH' &&
          req.url.path.endsWith('/file-42') &&
          req.url.queryParameters['uploadType'] == 'resumable') {
        patchedId = 'file-42';
        return http.Response(
          '',
          200,
          headers: {'location': 'https://upload.example.test/session-2'},
        );
      }
      if (req.method == 'PUT' &&
          req.url.toString() == 'https://upload.example.test/session-2') {
        uploaded.addAll(req.bodyBytes);
        return http.Response('', 200);
      }
      fail('Unexpected request: ${req.method} ${req.url}');
    });

    final drive = DriveBackup(
      client: client,
      authHeadersProvider: fakeAuth,
      chunkSize: 64,
    );
    final payload = Uint8List.fromList([9, 8, 7]);
    await drive.upload(payload);

    expect(patchedId, 'file-42');
    expect(uploaded, payload);
  });

  test(
    'download returns null when no backup exists and bytes when found',
    () async {
      var hasFile = false;
      final client = MockClient((req) async {
        if (req.method == 'GET' && req.url.path == '/drive/v3/files') {
          return http.Response(
            jsonEncode({
              'files': hasFile
                  ? [
                      {'id': 'file-7'},
                    ]
                  : <Object>[],
            }),
            200,
          );
        }
        if (req.method == 'GET' &&
            req.url.path.endsWith('/file-7') &&
            req.url.queryParameters['alt'] == 'media') {
          return http.Response.bytes([42, 43, 44], 200);
        }
        fail('Unexpected request: ${req.method} ${req.url}');
      });

      final drive = DriveBackup(client: client, authHeadersProvider: fakeAuth);
      expect(await drive.download(), isNull);
      hasFile = true;
      expect(await drive.download(), Uint8List.fromList([42, 43, 44]));
    },
  );

  test('surfaces HTTP errors as DriveBackupException', () async {
    final client = MockClient((_) async => http.Response('quota', 403));
    final drive = DriveBackup(client: client, authHeadersProvider: fakeAuth);
    await expectLater(
      drive.download(),
      throwsA(
        isA<DriveBackupException>().having(
          (e) => e.message,
          'message',
          contains('403'),
        ),
      ),
    );
  });
}
