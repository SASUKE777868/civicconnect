import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/file_checker.dart';

import '../models/complaint_draft.dart';

/// Service responsible for preserving unfinished complaint drafts across navigation and application restarts.
/// Persists only necessary draft metadata to SharedPreferences while safely verifying local file availability.
class DraftStorageService {
  DraftStorageService({SharedPreferences? prefs}) : _customPrefs = prefs;

  final SharedPreferences? _customPrefs;
  static const String _draftKey = 'civicconnect_saved_draft_v1';

  Future<SharedPreferences> get _prefs async =>
      _customPrefs ?? await SharedPreferences.getInstance();

  /// Saves the current draft to local storage.
  Future<void> saveDraft(ComplaintDraft draft) async {
    // Only save if draft has at least one meaningful field populated
    final hasContent = draft.hasCategory ||
        draft.title.trim().isNotEmpty ||
        draft.description.trim().isNotEmpty ||
        draft.photoAttached ||
        draft.localImagePath != null ||
        draft.remoteImagePath != null ||
        draft.streetAddress.trim().isNotEmpty ||
        draft.latitude != null;

    if (!hasContent) {
      return;
    }

    try {
      final prefs = await _prefs;
      final jsonString = jsonEncode(draft.toJson());
      await prefs.setString(_draftKey, jsonString);
    } catch (e) {
      debugPrint('Failed to save complaint draft locally: $e');
    }
  }

  /// Checks if a valid saved draft exists without full deserialization.
  Future<bool> hasDraft() async {
    try {
      final prefs = await _prefs;
      return prefs.containsKey(_draftKey);
    } catch (_) {
      return false;
    }
  }

  /// Loads the saved complaint draft from local storage.
  /// Validates local file references and removes stale paths if the image file was deleted.
  Future<ComplaintDraft?> loadDraft() async {
    try {
      final prefs = await _prefs;
      final rawJson = prefs.getString(_draftKey);
      if (rawJson == null || rawJson.trim().isEmpty) return null;

      final Map<String, dynamic> data = jsonDecode(rawJson) as Map<String, dynamic>;
      final draft = ComplaintDraft.fromJson(data);

      // Verify local file reference still exists if not running on web
      if (!kIsWeb && draft.localImagePath != null) {
        final exists = checkLocalFileExists(draft.localImagePath!);
        if (!exists) {
          draft.localImagePath = null;
          if (draft.remoteImagePath == null) {
            draft.photoAttached = false;
          }
        }
      }

      return draft;
    } catch (e) {
      debugPrint('Failed to load complaint draft: $e');
      return null;
    }
  }

  /// Discards the saved complaint draft and cleans up local temporary files safely.
  Future<void> discardDraft() async {
    try {
      final prefs = await _prefs;
      final rawJson = prefs.getString(_draftKey);
      if (rawJson != null && !kIsWeb) {
        try {
          final Map<String, dynamic> data = jsonDecode(rawJson) as Map<String, dynamic>;
          final localPath = data['localImagePath'] as String?;
          if (localPath != null && localPath.contains('civicconnect_temp')) {
            deleteLocalFileIfExists(localPath);
          }
        } catch (_) {}
      }
      await prefs.remove(_draftKey);
    } catch (e) {
      debugPrint('Failed to discard draft: $e');
    }
  }
}
