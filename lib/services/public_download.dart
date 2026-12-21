import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:html/parser.dart' as html;

/// Fetch a public HTTPS page or image without cookies, credentials or scripts.
class PublicDownload {
  static const imageByteLimit = 5 * 1024 * 1024;
  static const _htmlTypes = {'text/html', 'application/xhtml+xml'};

  static bool isPublic(InternetAddress ip) {
    final b = ip.rawAddress;
    if (b.length == 16) return b.first & 0xe0 == 0x20;
    return ![0, 10, 127].contains(b[0]) &&
        b[0] < 224 &&
        !(b[0] == 169 && b[1] == 254) &&
        !(b[0] == 172 && b[1] >= 16 && b[1] < 32) &&
        !(b[0] == 192 && b[1] == 168) &&
        !(b[0] == 100 && b[1] >= 64 && b[1] < 128);
  }

  static Future<Uint8List> get(Uri url, {required bool image}) async =>
      (await _fetch(url, image: image)).bytes;

  /// Accept a direct image or the image advertised by a public share page.
  static Future<Uint8List> getSharedImage(String input) async {
    final trimmed = input.trim();
    final shared = RegExp(r'https://[^\s<>\x22\x27]+', caseSensitive: false)
        .firstMatch(trimmed)
        ?.group(0);
    final uri = Uri.tryParse(shared ?? trimmed);
    if (uri == null || !_validUri(uri)) {
      throw const FormatException('invalidLink');
    }

    final download = _driveDownloadUri(uri);
    final page = await _fetch(download, image: true, allowSharePage: true);
    if (!_htmlTypes.contains(page.type)) return page.bytes;
    // A Drive download which returns HTML is usually a permission or
    // confirmation page. Its preview metadata is not the user's file.
    if (download.host == 'drive.google.com' ||
        page.uri.host == 'accounts.google.com') {
      throw const FormatException('missingImage');
    }

    final document = html.parse(utf8.decode(page.bytes, allowMalformed: true));
    for (final selector in [
      'meta[property="og:image:secure_url"]',
      'meta[property="og:image"]',
      'meta[name="twitter:image"], meta[property="twitter:image"]',
      'link[rel="image_src"]',
    ]) {
      final meta = document.querySelector(selector);
      final value =
          (meta?.attributes['content'] ?? meta?.attributes['href'])?.trim();
      if (value == null || value.isEmpty) continue;
      final relative = Uri.tryParse(value);
      if (relative == null) continue;
      final image = page.uri.resolveUri(relative);
      if (!_validUri(image) || image == page.uri) continue;
      return get(image, image: true);
    }
    throw const FormatException('missingImage');
  }

  static Uri _driveDownloadUri(Uri url) {
    if (url.host != 'drive.google.com') return url;
    final segments = url.pathSegments;
    final id =
        segments.length >= 3 && segments[0] == 'file' && segments[1] == 'd'
            ? segments[2]
            : (url.path == '/open' || url.path == '/uc')
                ? url.queryParameters['id']
                : null;
    if (id == null || !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(id)) return url;
    return Uri.https('drive.google.com', '/uc', {
      'export': 'download',
      'id': id,
      if (url.queryParameters['resourcekey'] case final String key)
        'resourcekey': key,
    });
  }

  static bool _validUri(Uri uri) =>
      uri.isScheme('https') &&
      uri.userInfo.isEmpty &&
      uri.host.isNotEmpty &&
      uri.port == 443;

  static Future<({Uint8List bytes, Uri uri, String type})> _fetch(
    Uri url, {
    required bool image,
    bool allowSharePage = false,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 7)
      ..findProxy = (_) => 'DIRECT';
    client.connectionFactory = (uri, proxy, port) async {
      final ips = await InternetAddress.lookup(uri.host);
      final ip = ips.where(isPublic).first;
      // The custom HttpClient factory must complete TLS itself. Pin the
      // validated address while keeping the original host for certificate checks.
      final tcp = await Socket.startConnect(ip, uri.port);
      final secure = tcp.socket
          .then((socket) => SecureSocket.secure(socket, host: uri.host));
      return ConnectionTask.fromSocket(secure, tcp.cancel);
    };
    try {
      return await _read(client, url, image, allowSharePage)
          .timeout(const Duration(seconds: 16));
    } finally {
      client.close(force: true);
    }
  }

  static Future<({Uint8List bytes, Uri uri, String type})> _read(
    HttpClient client,
    Uri url,
    bool image,
    bool allowSharePage,
  ) async {
    for (var hop = 0; hop <= 4; hop++) {
      if (!_validUri(url)) throw const FormatException('invalidLink');
      final request = await client.getUrl(url);
      request.followRedirects = false;
      request.headers.set(
        HttpHeaders.acceptHeader,
        image ? 'image/*, */*;q=0.5' : 'text/html, application/xhtml+xml',
      );
      final response = await request.close();
      if (response.isRedirect) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        await response.listen(null).cancel();
        if (location == null) throw const FormatException('invalidLink');
        url = url.resolve(location);
        continue;
      }

      final type = response.headers.contentType?.mimeType ?? '';
      final isPage = _htmlTypes.contains(type);
      // Some CDNs and Drive serve downloadable images as binary attachments.
      // The image decoder still validates the bytes before any logo is saved.
      final accepted = image
          ? type.startsWith('image/') ||
              type == 'application/octet-stream' ||
              type.isEmpty ||
              (allowSharePage && isPage)
          : isPage;
      if (response.statusCode != 200 || !accepted) {
        throw FormatException(image ? 'missingImage' : 'Unsupported response');
      }
      final limit = image && !isPage ? imageByteLimit : 3 * 1024 * 1024;
      if (response.contentLength > limit) {
        throw const FormatException('tooLarge');
      }
      final data = BytesBuilder(copy: false);
      await for (final bytes in response) {
        if (data.length + bytes.length > limit) {
          throw const FormatException('tooLarge');
        }
        data.add(bytes);
      }
      return (bytes: data.takeBytes(), uri: url, type: type);
    }
    throw const FormatException('invalidLink');
  }
}
