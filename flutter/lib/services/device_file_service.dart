import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'production_api_v63.dart';

enum CreatorOSFileType { image, video, audio, project, other }

class CreatorOSDeviceFile {
  final String id;
  final String name;
  final String extension;
  final CreatorOSFileType type;
  final PlatformFile source;

  const CreatorOSDeviceFile({
    required this.id,
    required this.name,
    required this.extension,
    required this.type,
    required this.source,
  });

  int get sizeBytes => source.lengthSync() ?? 0;
  Future<Uint8List> readBytes() => source.readAsBytes();
}

class DeviceFileService {
  static CreatorOSFileType classify(String name) {
    final ext = name.split('.').last.toLowerCase();
    if ({'png', 'jpg', 'jpeg', 'webp', 'gif', 'bmp', 'svg'}.contains(ext)) return CreatorOSFileType.image;
    if ({'mp4', 'mov', 'm4v', 'mkv', 'webm', 'avi'}.contains(ext)) return CreatorOSFileType.video;
    if ({'mp3', 'wav', 'm4a', 'aac', 'flac', 'ogg', 'opus'}.contains(ext)) return CreatorOSFileType.audio;
    if ({'creatoros', 'json'}.contains(ext)) return CreatorOSFileType.project;
    return CreatorOSFileType.other;
  }

  static Future<List<CreatorOSDeviceFile>> pickFiles({
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    bool allowMultiple = true,
  }) async {
    final result = await FilePicker.pickFiles(type: type, allowedExtensions: allowedExtensions, allowMultiple: allowMultiple, withData: true);
    if (result == null) return const [];
    final files = <CreatorOSDeviceFile>[];
    for (final file in result.files) {
      files.add(CreatorOSDeviceFile(id: DateTime.now().microsecondsSinceEpoch.toString() + '_' + file.name, name: file.name, extension: file.extension ?? '', type: classify(file.name), source: file));
    }
    return files;
  }

  static Future<List<CreatorOSDeviceFile>> pickMedia({bool allowMultiple = true}) => pickFiles(type: FileType.media, allowMultiple: allowMultiple);
  static Future<List<CreatorOSDeviceFile>> pickImages({bool allowMultiple = true}) => pickFiles(type: FileType.image, allowMultiple: allowMultiple);
  static Future<List<CreatorOSDeviceFile>> pickAudio({bool allowMultiple = true}) => pickFiles(type: FileType.audio, allowMultiple: allowMultiple);

  static Future<String?> saveBytes({required Uint8List bytes, required String fileName, FileType type = FileType.any, List<String>? allowedExtensions}) =>
      FilePicker.saveFile(fileName: fileName, bytes: bytes, type: type, allowedExtensions: allowedExtensions);

  static Future<bool> copyShareLink(String link) async {
    if (link.trim().isEmpty) return false;
    await Clipboard.setData(ClipboardData(text: link.trim()));
    return true;
  }

  static Future<ShareResult> shareLink(
    String link, {
    String? title,
    String? text,
  }) {
    final body = text == null || text.trim().isEmpty ? link : '${text.trim()}\n\n$link';
    return SharePlus.instance.share(ShareParams(title: title, text: body));
  }

  static Future<String?> saveDeviceFile(CreatorOSDeviceFile file) async => saveBytes(bytes: await file.readBytes(), fileName: file.name);

  static Future<ShareResult> shareFile(
    CreatorOSDeviceFile file, {
    String? text,
    String? title,
  }) {
    return SharePlus.instance.share(ShareParams(title: title ?? file.name, text: text, files: [
      XFile.fromData(file.bytes, name: file.name, mimeType: mimeFor(file.extension)),
    ]));
  }

  static Future<Map<String, dynamic>> publishAndCreateShareLink(
    CreatorOSDeviceFile file, {
    int expiresInHours = 168,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null || token.isEmpty) throw Exception('Please sign in before creating a share link.');
    final api = CreatorOSProductionApiV63(token: token);
    final uploaded = await api.uploadAsset(name: file.name, mimeType: mimeFor(file.extension), bytes: file.bytes);
    final assetId = uploaded['id']?.toString();
    if (assetId == null || assetId.isEmpty) throw Exception('CreatorOS did not return an asset ID.');
    return api.createShareLink(assetId: assetId, expiresInHours: expiresInHours);
  }
  static String mimeFor(String extension) {
    switch (extension.toLowerCase()) {
      case 'png': return 'image/png';
      case 'jpg':
      case 'jpeg': return 'image/jpeg';
      case 'webp': return 'image/webp';
      case 'gif': return 'image/gif';
      case 'mp4': return 'video/mp4';
      case 'mov': return 'video/quicktime';
      case 'mp3': return 'audio/mpeg';
      case 'wav': return 'audio/wav';
      case 'm4a': return 'audio/mp4';
      default: return 'application/octet-stream';
    }
  }
}