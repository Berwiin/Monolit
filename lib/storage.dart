import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedPrompt {
  final String text;
  final String target; // 'mj' nebo 'nb'
  final String scene;
  final int createdAt;

  SavedPrompt({
    required this.text,
    required this.target,
    required this.scene,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'text': text,
        'target': target,
        'scene': scene,
        'createdAt': createdAt,
      };

  static SavedPrompt? fromJson(dynamic j) {
    if (j is! Map) return null;
    final text = j['text'];
    if (text is! String) return null;
    return SavedPrompt(
      text: text,
      target: (j['target'] as String?) ?? 'mj',
      scene: (j['scene'] as String?) ?? '',
      createdAt: (j['createdAt'] as num?)?.toInt() ?? 0,
    );
  }
}

class Store extends ChangeNotifier {
  static const _favKey = 'favorites_v1';
  static const _histKey = 'history_v1';
  static const _maxHistory = 60;

  SharedPreferences? _prefs;
  List<SavedPrompt> favorites = [];
  List<SavedPrompt> history = [];

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      favorites = _read(_favKey);
      history = _read(_histKey);
    } catch (_) {
      favorites = [];
      history = [];
    }
    notifyListeners();
  }

  List<SavedPrompt> _read(String key) {
    final raw = _prefs?.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return [];
      return list.map(SavedPrompt.fromJson).whereType<SavedPrompt>().toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _write(String key, List<SavedPrompt> list) async {
    await _prefs?.setString(key, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  bool isFavorite(String text) => favorites.any((f) => f.text == text);

  Future<void> toggleFavorite(SavedPrompt p) async {
    final i = favorites.indexWhere((f) => f.text == p.text);
    if (i >= 0) {
      favorites.removeAt(i);
    } else {
      favorites.insert(0, p);
    }
    notifyListeners();
    await _write(_favKey, favorites);
  }

  Future<void> addHistory(SavedPrompt p) async {
    history.removeWhere((h) => h.text == p.text);
    history.insert(0, p);
    if (history.length > _maxHistory) {
      history = history.sublist(0, _maxHistory);
    }
    notifyListeners();
    await _write(_histKey, history);
  }

  Future<void> removeFavorite(SavedPrompt p) async {
    favorites.removeWhere((f) => f.text == p.text && f.createdAt == p.createdAt);
    notifyListeners();
    await _write(_favKey, favorites);
  }

  Future<void> removeHistory(SavedPrompt p) async {
    history.removeWhere((h) => h.text == p.text && h.createdAt == p.createdAt);
    notifyListeners();
    await _write(_histKey, history);
  }

  Future<void> clearHistory() async {
    history = [];
    notifyListeners();
    await _write(_histKey, history);
  }
}

final Store store = Store();
