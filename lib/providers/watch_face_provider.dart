import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/watch_face.dart';
import '../models/user_watch_face.dart';
import '../data/watch_faces_data.dart';
import '../services/cloud_storage_service.dart';

class WatchFaceProvider extends ChangeNotifier {
  List<WatchFace> _watchFaces = [];
  List<UserWatchFace> _userWatchFaces = [];
  String _selectedCategory = 'All';
  String _searchQuery = '';
  bool _isLoading = false;

  final List<String> categories = ['All', 'AMOLED', 'Gaming', 'Minimal', 'Anime'];
  final CloudStorageService _cloudService = CloudStorageService();

  // ─── Getters ────────────────────────────────────────────────────────────────
  bool get isLoading => _isLoading;
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;

  List<UserWatchFace> get userWatchFaces => List.unmodifiable(_userWatchFaces);

  /// All watch faces (built-in + user) merged and filtered.
  List<FeedItem> get feedItems {
    final builtIn = _filteredBuiltIn
        .map((w) => FeedItem.builtin(w))
        .toList();
    final user = _filteredUser
        .map((u) => FeedItem.user(u))
        .toList();
    // User faces first (newest at top), then built-in
    return [...user, ...builtIn];
  }

  List<WatchFace> get _filteredBuiltIn {
    List<WatchFace> f = _watchFaces;
    if (_selectedCategory != 'All') {
      f = f.where((w) => w.category == _selectedCategory).toList();
    }
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      f = f
          .where((w) =>
              w.name.toLowerCase().contains(q) ||
              w.designer.toLowerCase().contains(q) ||
              w.tags.any((t) => t.toLowerCase().contains(q)))
          .toList();
    }
    return f;
  }

  List<UserWatchFace> get _filteredUser {
    List<UserWatchFace> f = _userWatchFaces;
    if (_selectedCategory != 'All') {
      f = f.where((u) => u.category == _selectedCategory).toList();
    }
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      f = f
          .where((u) =>
              u.title.toLowerCase().contains(q) ||
              u.designer.toLowerCase().contains(q))
          .toList();
    }
    return f;
  }

  List<FeedItem> get favorites {
    final builtIn = _watchFaces
        .where((w) => w.isFavorite)
        .map((w) => FeedItem.builtin(w))
        .toList();
    final user = _userWatchFaces
        .where((u) => u.isFavorite)
        .map((u) => FeedItem.user(u))
        .toList();
    return [...user, ...builtIn];
  }

  // ─── Init ────────────────────────────────────────────────────────────────────
  WatchFaceProvider() {
    _initData();
  }

  Future<void> _initData() async {
    _isLoading = true;
    notifyListeners();

    _watchFaces = List.from(sampleWatchFaces);
    await _loadBuiltInFavorites();
    _userWatchFaces = await _cloudService.fetchAll();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> refreshUserFaces() async {
    _userWatchFaces = await _cloudService.fetchAll();
    notifyListeners();
  }

  // ─── Built-in favorites (SharedPrefs) ────────────────────────────────────────
  Future<void> _loadBuiltInFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList('favorites') ?? [];
    for (int i = 0; i < _watchFaces.length; i++) {
      if (ids.contains(_watchFaces[i].id)) {
        _watchFaces[i] = _watchFaces[i].copyWith(isFavorite: true);
      }
    }
  }

  Future<void> _saveBuiltInFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final ids =
        _watchFaces.where((w) => w.isFavorite).map((w) => w.id).toList();
    await prefs.setStringList('favorites', ids);
  }

  // ─── Toggle favorite ────────────────────────────────────────────────────────
  Future<void> toggleFavorite(String id, {bool isUser = false}) async {
    if (isUser) {
      final idx = _userWatchFaces.indexWhere((u) => u.id == id);
      if (idx >= 0) {
        _userWatchFaces[idx].isFavorite = !_userWatchFaces[idx].isFavorite;
        await _cloudService.save(_userWatchFaces[idx]);
        notifyListeners();
      }
    } else {
      final idx = _watchFaces.indexWhere((w) => w.id == id);
      if (idx >= 0) {
        _watchFaces[idx] =
            _watchFaces[idx].copyWith(isFavorite: !_watchFaces[idx].isFavorite);
        notifyListeners();
        await _saveBuiltInFavorites();
      }
    }
  }

  // ─── User watch face operations ──────────────────────────────────────────────
  Future<void> saveUserWatchFace(UserWatchFace face) async {
    await _cloudService.save(face);
    await refreshUserFaces();
  }

  Future<void> deleteUserWatchFace(String id) async {
    await _cloudService.delete(id);
    _userWatchFaces.removeWhere((u) => u.id == id);
    notifyListeners();
  }

  UserWatchFace? getUserFaceById(String id) {
    try {
      return _userWatchFaces.firstWhere((u) => u.id == id);
    } catch (_) {
      return null;
    }
  }

  WatchFace? getBuiltinById(String id) {
    try {
      return _watchFaces.firstWhere((w) => w.id == id);
    } catch (_) {
      return null;
    }
  }

  // ─── Filters ────────────────────────────────────────────────────────────────
  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }
}

// ─── Feed item wrapper ───────────────────────────────────────────────────────
class FeedItem {
  final WatchFace? builtin;
  final UserWatchFace? user;
  const FeedItem.builtin(this.builtin) : user = null;
  const FeedItem.user(this.user) : builtin = null;

  bool get isUser => user != null;

  String get id => isUser ? user!.id : builtin!.id;
  String get name => isUser ? user!.title : builtin!.name;
  String get designer => isUser ? user!.designer : builtin!.designer;
  String get category => isUser ? user!.category : builtin!.category;
  String get imageUrl =>
      isUser ? (user!.localImagePath ?? user!.networkImageUrl ?? '') : builtin!.imageUrl;
  double get rating => isUser ? user!.rating : builtin!.rating;
  int get downloads => isUser ? user!.downloads : builtin!.downloads;
  bool get isFavorite => isUser ? user!.isFavorite : builtin!.isFavorite;
  String get description =>
      isUser ? user!.description : builtin!.description;
  List<String> get tags => isUser ? [] : builtin!.tags;
}
