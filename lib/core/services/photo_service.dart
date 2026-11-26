import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class PhotoService {
  static Future<String?> pick() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 85,
    );
    return file == null ? null : keep(file);
  }

  static Future<String> keep(XFile file) async {
    final bytes = await file.readAsBytes();
    if (kIsWeb) return 'data:image/jpeg;base64,${base64Encode(bytes)}';
    final dir = await getApplicationDocumentsDirectory();
    final photos = Directory('${dir.path}/oneline_photos');
    await photos.create(recursive: true);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final target = File('${photos.path}/$stamp.jpg');
    await target.writeAsBytes(bytes, flush: true);
    return target.path;
  }

  static Future<Uint8List?> read(String path) async {
    try {
      if (path.startsWith('data:')) return base64Decode(path.split(',').last);
      if (kIsWeb) return null;
      final file = File(path);
      if (await file.exists()) return file.readAsBytes();
      // iOS container paths can change after an app update. Resolve old paths
      // against the current documents directory, preserving the original file.
      final dir = await getApplicationDocumentsDirectory();
      final marker = path.indexOf('/Documents/');
      if (marker >= 0) {
        final candidate = File(dir.path + path.substring(marker + 10));
        if (await candidate.exists()) return candidate.readAsBytes();
      }
    } catch (_) {
      /* A missing old photo must not hide the sentence. */
    }
    return null;
  }
}
