import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import '../core/config/app_config.dart';

class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  void close() => _client.close();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _client.send(request..headers.addAll(_headers));
  }
}

class GoogleDriveService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: AppConfig.googleWebClientId.isNotEmpty
        ? AppConfig.googleWebClientId
        : null,
    scopes: [
      'email',
      drive.DriveApi.driveFileScope,
    ],
  );

  static Future<T> withDrive<T>(
      String email, Future<T> Function(drive.DriveApi) action,
      {bool interactive = false}) async {
    var account = await _googleSignIn.signInSilently();
    if (account == null && interactive) account = await _googleSignIn.signIn();
    if (account == null || account.email.toLowerCase() != email.toLowerCase()) {
      throw StateError('Google account mismatch');
    }
    if (interactive &&
        !await _googleSignIn.requestScopes([drive.DriveApi.driveFileScope])) {
      throw StateError('Google Drive permission required');
    }
    final client = GoogleAuthClient(await account.authHeaders);
    try {
      return await action(drive.DriveApi(client))
          .timeout(const Duration(seconds: 45));
    } finally {
      client.close();
    }
  }

  static Future<String> ensureFolder(drive.DriveApi api, String name) async {
    Future<String> folder(String parent, String label) async {
      final escaped = label.replaceAll(r'\', r'\\').replaceAll("'", r"\'");
      final result = await api.files.list(
          q: "mimeType = 'application/vnd.google-apps.folder' and name = '$escaped' and '$parent' in parents and trashed = false",
          spaces: 'drive',
          $fields: 'files(id)');
      final id = result.files?.firstOrNull?.id;
      if (id != null) return id;
      final created = await api.files.create(
          drive.File()
            ..name = label
            ..parents = [parent]
            ..mimeType = 'application/vnd.google-apps.folder',
          $fields: 'id');
      return created.id!;
    }

    return folder(await folder('root', 'AppliQ'), name);
  }

  static const List<String> allowedDocumentExtensions = [
    'pdf',
    'doc',
    'docx',
    'png',
    'jpg',
    'jpeg',
  ];

  /// Picks a document from local storage and uploads it to user's personal Google Drive
  /// in the path: `AppliQ / [companyName]_[positionTitle]`
  static Future<Map<String, String>?> pickAndUploadDocument({
    required String companyName,
    required String positionTitle,
  }) async {
    // Mitigasi bug sistem SAF / DocumentsUI pada Android:
    // Menggunakan FileType.any untuk mencegah freeze/blank drawer pada provider Google Drive
    // saat memproses MIME type gabungan dokumen dan gambar di Android OS.
    final result = await FilePicker.pickFiles(
      type: FileType.any,
      withData: kIsWeb,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final pickedFile = result.files.first;

    // Validasi ekstensi di layer Dart agar kompatibel dan aman di semua perangkat
    final extension =
        (pickedFile.extension != null && pickedFile.extension!.isNotEmpty)
            ? pickedFile.extension!.toLowerCase()
            : (pickedFile.name.contains('.')
                ? pickedFile.name.split('.').last.toLowerCase()
                : '');

    if (!allowedDocumentExtensions.contains(extension)) {
      throw Exception(
        'Format berkas ".$extension" tidak didukung. Harap pilih berkas PDF, DOC, DOCX, PNG, atau JPG.',
      );
    }

    // Batasi ukuran file maksimal 25 MB untuk mencegah OOM / pemborosan kuota
    const maxFileSizeBytes = 25 * 1024 * 1024;
    if (pickedFile.size > maxFileSizeBytes) {
      throw Exception('Ukuran berkas melebihi batas maksimal 25 MB.');
    }

    // Authenticate with Google Drive Scope
    GoogleSignInAccount? googleUser = _googleSignIn.currentUser;
    googleUser ??= await _googleSignIn.signInSilently();
    googleUser ??= await _googleSignIn.signIn();

    if (googleUser == null) {
      throw Exception('Autentikasi Google Drive dibatalkan.');
    }

    final authHeaders = await googleUser.authHeaders;
    final authenticateClient = GoogleAuthClient(authHeaders);
    final driveApi = drive.DriveApi(authenticateClient);

    // 2. Locate or create subfolder '[Company]_[Job]' inside 'AppliQ'
    final cleanCompany =
        companyName.trim().isEmpty ? 'Company' : companyName.trim();
    final cleanPosition =
        positionTitle.trim().isEmpty ? 'Job' : positionTitle.trim();
    final subFolderName = '${cleanCompany}_$cleanPosition'
        .replaceAll(RegExp(r"['" "/\\?%*:|<> ]"), '_');
    final subFolderId = await ensureFolder(driveApi, subFolderName);
    // 3. Prepare media stream and upload file
    drive.Media media;
    if (kIsWeb || pickedFile.bytes != null) {
      media = drive.Media(
        Stream.value(pickedFile.bytes!),
        pickedFile.size,
      );
    } else {
      final file = File(pickedFile.path!);
      media = drive.Media(file.openRead(), await file.length());
    }

    final fileToUpload = drive.File()
      ..name = pickedFile.name
      ..parents = [subFolderId];

    final uploadedFile = await driveApi.files.create(
      fileToUpload,
      uploadMedia: media,
      $fields: 'id, name, webViewLink, webContentLink',
    );

    final viewLink = uploadedFile.webViewLink ??
        'https://drive.google.com/file/d/${uploadedFile.id}/view';

    return {
      'fileName': pickedFile.name,
      'fileUrl': viewLink,
      'folderPath': 'AppliQ/$subFolderName',
      'fileId': uploadedFile.id ?? '',
    };
  }

  /// Extracts the Google Drive file ID from a URL or raw ID string
  static String? extractFileId(String urlOrId) {
    final trimmed = urlOrId.trim();
    if (trimmed.isEmpty) return null;
    if (!trimmed.contains('/') && !trimmed.contains('.')) {
      return trimmed;
    }
    final match = RegExp(r'\/d\/([a-zA-Z0-9_-]+)').firstMatch(trimmed);
    if (match != null) return match.group(1);
    final idParamMatch = RegExp(r'[?&]id=([a-zA-Z0-9_-]+)').firstMatch(trimmed);
    if (idParamMatch != null) return idParamMatch.group(1);
    return null;
  }

  /// Deletes a file from Google Drive permanently
  static Future<bool> deleteDocument(String urlOrId) async {
    final fileId = extractFileId(urlOrId);
    if (fileId == null || fileId.isEmpty) {
      return false;
    }

    GoogleSignInAccount? googleUser = _googleSignIn.currentUser;
    googleUser ??= await _googleSignIn.signInSilently();
    googleUser ??= await _googleSignIn.signIn();

    if (googleUser == null) {
      throw Exception('Autentikasi Google Drive dibatalkan.');
    }

    final authHeaders = await googleUser.authHeaders;
    final authenticateClient = GoogleAuthClient(authHeaders);
    final driveApi = drive.DriveApi(authenticateClient);

    try {
      await driveApi.files.delete(fileId);
      return true;
    } catch (e) {
      // If the file is already deleted or not found (404), consider operation successful
      if (e.toString().contains('404') || e.toString().contains('notFound')) {
        return true;
      }
      rethrow;
    }
  }
}
