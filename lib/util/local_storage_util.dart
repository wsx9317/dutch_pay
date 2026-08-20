import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

abstract final class LocalStorageUtil {
  static const String draftKey = 'dutch_pay_draft_v2';
  static const String historyKey = 'dutch_pay_history_v2';

  static Map<String, dynamic>? readDraft(SharedPreferences preferences) {
    final rawDraft = preferences.getString(draftKey);
    if (rawDraft == null || rawDraft.isEmpty) {
      return null;
    }

    return Map<String, dynamic>.from(
      json.decode(rawDraft) as Map<String, dynamic>,
    );
  }

  static List<Map<String, dynamic>> readHistory(SharedPreferences preferences) {
    final rawHistory = preferences.getString(historyKey);
    if (rawHistory == null || rawHistory.isEmpty) {
      return const [];
    }

    return (json.decode(rawHistory) as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  static Future<void> writeDraft(
    SharedPreferences preferences,
    Map<String, dynamic> draft,
  ) {
    return preferences.setString(draftKey, json.encode(draft));
  }

  static Future<void> writeHistory(
    SharedPreferences preferences,
    List<Map<String, dynamic>> history,
  ) {
    return preferences.setString(historyKey, json.encode(history));
  }
}
