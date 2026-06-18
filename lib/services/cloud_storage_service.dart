import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_watch_face.dart';

/// CloudStorageService simulates a cloud database using SharedPreferences
/// for metadata and local filesystem for images.
/// On web, image bytes are stored as base64.
class CloudStorageService {
  static const String _collectionKey = 'user_watch_faces_v1';
  static final CloudStorageService _instance = CloudStorageService._internal();
  factory CloudStorageService() => _instance;
  CloudStorageService._internal();

  // ─── Save image to local storage ────────────────────────────────────────────
  Future<String?> saveImageLocally(String sourcePath) async {
    if (kIsWeb) return sourcePath;
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final imagesDir = Directory('${appDir.path}/watch_face_images');
      if (!await imagesDir.exists()) await imagesDir.create(recursive: true);

      final fileName =
          'wf_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final destFile = File('${imagesDir.path}/$fileName');
      await File(sourcePath).copy(destFile.path);
      return destFile.path;
    } catch (e) {
      debugPrint('saveImageLocally error: $e');
      return sourcePath;
    }
  }

  // ─── CRUD ────────────────────────────────────────────────────────────────────
  Future<List<UserWatchFace>> fetchAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_collectionKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) =>
              UserWatchFace.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      debugPrint('fetchAll error: $e');
      return [];
    }
  }

  Future<void> save(UserWatchFace face) async {
    final all = await fetchAll();
    final idx = all.indexWhere((f) => f.id == face.id);
    if (idx >= 0) {
      all[idx] = face;
    } else {
      all.insert(0, face);
    }
    await _persist(all);
  }

  Future<void> delete(String id) async {
    final all = await fetchAll();
    all.removeWhere((f) => f.id == id);
    await _persist(all);
  }

  Future<void> _persist(List<UserWatchFace> faces) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(faces.map((f) => f.toMap()).toList());
    await prefs.setString(_collectionKey, encoded);
  }

  Future<void> toggleFavorite(String id) async {
    final all = await fetchAll();
    final idx = all.indexWhere((f) => f.id == id);
    if (idx >= 0) {
      all[idx].isFavorite = !all[idx].isFavorite;
      await _persist(all);
    }
  }
}
