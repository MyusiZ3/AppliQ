import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;
import 'dart:ui' as ui;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/job_application.dart';
import '../data/models/user_profile.dart';
import 'google_drive_service.dart';
import 'public_download.dart';

String companyKey(String name) =>
    name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

List<List<JobApplication>> groupCompanies(List<JobApplication> apps) {
  final groups = <String, List<JobApplication>>{};
  for (final app in apps) {
    groups.putIfAbsent(companyKey(app.companyName), () => []).add(app);
  }
  return groups.values.toList();
}

/// Drive metadata identifies the owner and company. Only resized PNGs are cached.
class CompanyLogoService {
  static final revision = ValueNotifier(0);
  static final _inFlight = <String, Future<void>>{};
  // Keep the same bytes and share in-flight reads across matching avatars.
  // Missing logos are cached too, since most companies may use initials.
  static final _logoReads = LinkedHashMap<String, Future<Uint8List?>>();
  static const _memoryLogoLimit = 64;
  static const maxBytes = PublicDownload.imageByteLimit;
  static String key(String user, String name) =>
      sha256.convert(utf8.encode('$user:${companyKey(name)}')).toString();

  static Future<Uint8List> thumbnail(Uint8List data) async {
    if (data.length > maxBytes) throw const FormatException('tooLarge');
    if (data.isEmpty) throw const FormatException('invalidImage');
    final buffer = await ui.ImmutableBuffer.fromUint8List(data);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        final width = descriptor.width;
        final height = descriptor.height;
        if (width * height > 24000000)
          throw const FormatException('dimensions');
        final scale = 256 / (width > height ? width : height);
        final codec = await descriptor.instantiateCodec(
            targetWidth: (width * scale).round().clamp(1, 256),
            targetHeight: (height * scale).round().clamp(1, 256));
        try {
          final image = (await codec.getNextFrame()).image;
          try {
            final bytes =
                await image.toByteData(format: ui.ImageByteFormat.png);
            return bytes!.buffer.asUint8List();
          } finally {
            image.dispose();
          }
        } finally {
          codec.dispose();
        }
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }

  static Future<File> _file(String id) async =>
      File('${(await getApplicationSupportDirectory()).path}/logo_$id.png');

  static Future<Uint8List?> load(String user, String company) {
    final id = key(user, company);
    final cached = _logoReads.remove(id);
    final read = cached ?? _readCachedLogo(id);
    _logoReads[id] = read;
    if (_logoReads.length > _memoryLogoLimit) {
      _logoReads.remove(_logoReads.keys.first);
    }
    return read;
  }

  static Future<Uint8List?> _readCachedLogo(String id) async {
    try {
      final file = await _file(id);
      return await file.exists() ? await file.readAsBytes() : null;
    } catch (_) {
      _logoReads.remove(id);
      return null;
    }
  }

  static Future<List<drive.File>> _list(drive.DriveApi api, String user) async {
    final list = <drive.File>[];
    String? token;
    do {
      final page = await api.files.list(
          q: "trashed = false and appProperties has { key='appliqOwner' and value='${key(user, '')}' }",
          spaces: 'drive',
          pageToken: token,
          $fields: 'nextPageToken,files(id,appProperties,md5Checksum,size)');
      list.addAll(page.files ?? []);
      token = page.nextPageToken;
    } while (token != null);
    return list;
  }

  static Future<void> refresh(UserProfile user, {bool force = false}) async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    final prefs = await SharedPreferences.getInstance();
    final stamp = 'logos_checked_${user.id}';
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!force &&
        now - (prefs.getInt(stamp) ?? 0) <
            const Duration(days: 1).inMilliseconds) {
      return;
    }
    final running = _inFlight[user.id];
    if (running != null) {
      if (!force) return;
      try {
        await running;
      } catch (_) {}
    }
    var changed = false;
    final sync = GoogleDriveService.withDrive(user.email, (api) async {
      final list = await _list(api, user.id);
      final keys = <String>{};
      for (final item in list) {
        final id = item.appProperties?['company'];
        if (id == null || !RegExp(r'^[a-f0-9]{64}$').hasMatch(id)) continue;
        keys.add(id);
        final file = await _file(id);
        if (await file.exists() &&
            prefs.getString('logo_version_$id') == item.md5Checksum) {
          continue;
        }
        if ((int.tryParse(item.size ?? '') ?? 0) > maxBytes) continue;
        final media = await api.files.get(item.id!,
            downloadOptions: drive.DownloadOptions.fullMedia) as drive.Media;
        final bytes = BytesBuilder();
        await for (final chunk in media.stream) {
          if (bytes.length + chunk.length > maxBytes) {
            throw const FormatException();
          }
          bytes.add(chunk);
        }
        await file.writeAsBytes(await thumbnail(bytes.takeBytes()),
            flush: true);
        changed = true;
        _logoReads.remove(id);
        await prefs.setString('logo_version_$id', item.md5Checksum ?? '');
      }
      final index = 'logo_keys_${user.id}';
      for (final old in prefs.getStringList(index) ?? <String>[]) {
        if (!keys.contains(old)) {
          await _discard(old, prefs);
          changed = true;
        }
      }
      await prefs.setStringList(index, keys.toList());
      await prefs.setInt(stamp, now);
    }, interactive: force);
    _inFlight[user.id] = sync;
    try {
      await sync;
    } catch (_) {
      if (force) rethrow;
    } finally {
      _inFlight.remove(user.id);
      if (changed) revision.value++;
    }
  }

  static Future<void> _discard(String id, SharedPreferences prefs) async {
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(id)) return;
    final old = await _file(id);
    if (await old.exists()) await old.delete();
    _logoReads.remove(id);
    await prefs.remove('logo_version_$id');
  }

  static Future<void> save(
      UserProfile user, String oldName, String name, Uint8List? bytes) async {
    try {
      await _inFlight[user.id];
    } catch (_) {}
    final old = key(user.id, oldName), id = key(user.id, name);
    final prefs = await SharedPreferences.getInstance();
    final index = 'logo_keys_${user.id}';
    final keys = (prefs.getStringList(index) ?? []).toSet();
    await GoogleDriveService.withDrive(user.email, (api) async {
      final files = await _list(api, user.id);
      final existing =
          files.where((e) => e.appProperties?['company'] == old).firstOrNull;
      final meta = drive.File()
        ..appProperties = {
          'appliqOwner': key(user.id, ''),
          'company': bytes == null ? '' : id
        };
      if (bytes == null) {
        if (existing != null) await api.files.update(meta, existing.id!);
      } else {
        meta.name = '${name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')}.png';
        final media = drive.Media(Stream.value(bytes), bytes.length,
            contentType: 'image/png');
        final drive.File result;
        if (existing == null) {
          meta.parents = [
            await GoogleDriveService.ensureFolder(api, 'Company Logos')
          ];
          result = await api.files
              .create(meta, uploadMedia: media, $fields: 'md5Checksum');
        } else {
          result = await api.files.update(meta, existing.id!,
              uploadMedia: media, $fields: 'md5Checksum');
        }
        await (await _file(id)).writeAsBytes(bytes, flush: true);
        _logoReads.remove(id);
        await prefs.setString('logo_version_$id', result.md5Checksum ?? '');
        keys.add(id);
      }
      if (bytes == null || old != id) {
        await _discard(old, prefs);
        keys.remove(old);
      }
      await prefs.setStringList(index, keys.toList());
    }, interactive: true);
    revision.value++;
  }
}
