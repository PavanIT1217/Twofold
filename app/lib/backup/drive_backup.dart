import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import 'backup_bundle.dart';

/// Thrown when Google Drive can't be reached or the user cancels sign-in.
class DriveBackupException implements Exception {
  const DriveBackupException(this.message);

  final String message;

  @override
  String toString() => message;
}

typedef AuthHeadersProvider = Future<Map<String, String>> Function({
  required bool interactive,
});

/// Saves the encrypted backup in the hidden app-data folder of the user's
/// own Google Drive. Only Twofold can see that folder, and Twofold asks for
/// access to nothing else in the Drive.
class DriveBackup {
  DriveBackup({
    http.Client? client,
    this.authHeadersProvider,
    this.chunkSize = defaultChunkSize,
    this.requestTimeout = const Duration(seconds: 60),
  }) : _client = client ?? http.Client();

  static const _scopes = ['https://www.googleapis.com/auth/drive.appdata'];
  static const _api = 'https://www.googleapis.com/drive/v3/files';
  static const _upload = 'https://www.googleapis.com/upload/drive/v3/files';

  /// Google Drive resumable upload chunks must be multiples of 256 KiB.
  static const defaultChunkSize = 4 * 1024 * 1024;

  /// The Google OAuth "web" client id, passed at build time with
  /// `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`. Android needs it to issue
  /// tokens; see the README.
  /// Whether this build has a Google OAuth client, so Drive backup can work.
  static bool get configured => _serverClientId.isNotEmpty;

  static const _serverClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  final http.Client _client;
  final AuthHeadersProvider? authHeadersProvider;
  final int chunkSize;
  final Duration requestTimeout;
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: _serverClientId.isEmpty ? null : _serverClientId,
    );
    _initialized = true;
  }

  Future<Map<String, String>> _headers({required bool interactive}) async {
    if (authHeadersProvider != null) {
      return authHeadersProvider!(interactive: interactive);
    }
    try {
      await _ensureInitialized();
      var headers = await GoogleSignIn.instance.authorizationClient
          .authorizationHeaders(_scopes, promptIfNecessary: false);
      if (headers == null) {
        final lightweight = GoogleSignIn.instance
            .attemptLightweightAuthentication();
        if (lightweight != null) {
          await lightweight;
        }
        headers = await GoogleSignIn.instance.authorizationClient
            .authorizationHeaders(_scopes, promptIfNecessary: false);
      }
      if (headers == null && interactive) {
        if (GoogleSignIn.instance.supportsAuthenticate()) {
          await GoogleSignIn.instance.authenticate(scopeHint: _scopes);
        }
        headers = await GoogleSignIn.instance.authorizationClient
            .authorizationHeaders(_scopes, promptIfNecessary: true);
      }
      if (headers == null) {
        throw const DriveBackupException('Sign in to Google Drive to back up.');
      }
      return headers;
    } on GoogleSignInException catch (e) {
      throw DriveBackupException(
        e.code == GoogleSignInExceptionCode.canceled
            ? 'Google sign-in was cancelled.'
            : 'Google sign-in failed: ${e.description ?? e.code.name}',
      );
    }
  }

  /// Asks the user to allow Drive backups (shows Google's sign-in).
  Future<void> connect() => _headers(interactive: true);

  Future<String?> _findFileId(Map<String, String> headers) async {
    final uri = Uri.parse(_api).replace(
      queryParameters: {
        'spaces': 'appDataFolder',
        'q': "name = '${BackupBundle.fileName}' and trashed = false",
        'fields': 'files(id, modifiedTime)',
        'orderBy': 'modifiedTime desc',
      },
    );
    final response = await _client
        .get(uri, headers: headers)
        .timeout(requestTimeout);
    _check(response);
    final files = (jsonDecode(response.body) as Map)['files'] as List;
    return files.isEmpty ? null : (files.first as Map)['id'] as String;
  }

  /// Uploads the backup using Google Drive's resumable upload protocol,
  /// replacing the previous one. Supports vaults well beyond Drive's 5 MB
  /// multipart limit.
  Future<void> upload(Uint8List bytes, {bool interactive = false}) async {
    final headers = await _headers(interactive: interactive);
    final existing = await _findFileId(headers);
    final sessionUri = await _startResumableSession(
      headers: headers,
      existingFileId: existing,
      totalBytes: bytes.length,
    );
    await _uploadChunks(sessionUri: sessionUri, headers: headers, bytes: bytes);
  }

  Future<Uri> _startResumableSession({
    required Map<String, String> headers,
    required String? existingFileId,
    required int totalBytes,
  }) async {
    final initHeaders = {
      ...headers,
      'Content-Type': 'application/json; charset=UTF-8',
      'X-Upload-Content-Type': 'application/json',
      'X-Upload-Content-Length': '$totalBytes',
    };
    final http.Response response;
    if (existingFileId != null) {
      response = await _client
          .patch(
            Uri.parse('$_upload/$existingFileId?uploadType=resumable'),
            headers: initHeaders,
            body: jsonEncode({'name': BackupBundle.fileName}),
          )
          .timeout(requestTimeout);
    } else {
      response = await _client
          .post(
            Uri.parse('$_upload?uploadType=resumable'),
            headers: initHeaders,
            body: jsonEncode({
              'name': BackupBundle.fileName,
              'parents': ['appDataFolder'],
              'mimeType': 'application/json',
            }),
          )
          .timeout(requestTimeout);
    }
    _check(response);
    final location = response.headers['location'];
    if (location == null || location.isEmpty) {
      throw const DriveBackupException(
        'Google Drive did not return an upload session URL.',
      );
    }
    return Uri.parse(location);
  }

  Future<void> _uploadChunks({
    required Uri sessionUri,
    required Map<String, String> headers,
    required Uint8List bytes,
  }) async {
    final total = bytes.length;
    if (total == 0) {
      final response = await _client
          .put(
            sessionUri,
            headers: {
              ...headers,
              'Content-Type': 'application/json',
              'Content-Length': '0',
            },
          )
          .timeout(requestTimeout);
      _check(response);
      return;
    }
    var offset = 0;
    while (offset < total) {
      final endExclusive = (offset + chunkSize > total)
          ? total
          : offset + chunkSize;
      final isFinal = endExclusive == total;
      final slice = Uint8List.sublistView(bytes, offset, endExclusive);
      final response = await _client
          .put(
            sessionUri,
            headers: {
              ...headers,
              'Content-Type': 'application/json',
              'Content-Range': 'bytes $offset-${endExclusive - 1}/$total',
            },
            body: slice,
          )
          .timeout(requestTimeout);
      if (isFinal) {
        _check(response);
      } else if (response.statusCode != 308 &&
          (response.statusCode < 200 || response.statusCode >= 300)) {
        _check(response);
      }
      offset = endExclusive;
    }
  }

  /// Downloads the latest backup, or null if there isn't one.
  Future<Uint8List?> download() async {
    final headers = await _headers(interactive: true);
    final id = await _findFileId(headers);
    if (id == null) return null;
    final response = await _client
        .get(Uri.parse('$_api/$id?alt=media'), headers: headers)
        .timeout(requestTimeout);
    _check(response);
    return response.bodyBytes;
  }

  Future<void> disconnect() async {
    try {
      await _ensureInitialized();
      await GoogleSignIn.instance.disconnect();
    } on Object {
      // Already signed out or unavailable in tests.
    }
  }

  static void _check(http.Response response) {
    if (response.statusCode >= 300) {
      throw DriveBackupException(
        'Google Drive returned an error (${response.statusCode}).',
      );
    }
  }
}
