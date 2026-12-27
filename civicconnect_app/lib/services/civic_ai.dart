import 'dart:math' as math;

import '../models/complaint.dart';
import '../models/complaint_category.dart';
import 'civic_ml_engine.dart';

/// Result returned when CivicAI detects a likely duplicate active complaint nearby.
class CivicDuplicateMatch {
  const CivicDuplicateMatch({
    required this.complaintId,
    required this.title,
    required this.score,
    this.distanceMeters,
    required this.reason,
  });

  final String complaintId;
  final String title;
  final double score;
  final int? distanceMeters;
  final String reason;
}

/// Unified analysis output from CivicAI (powered by the 10,000-sample CivicML v5.0 engine).
class CivicAiAnalysis {
  const CivicAiAnalysis({
    required this.category,
    required this.confidencePercent,
    required this.isUrgent,
    required this.urgencyReason,
    required this.department,
    required this.slaHours,
    required this.suggestedTitle,
    required this.polishedDescription,
    required this.matchedSignals,
    required this.topProbabilities,
    required this.modelSummary,
  });

  final ComplaintCategory category;
  final int confidencePercent;
  final bool isUrgent;
  final String urgencyReason;
  final String department;
  final int slaHours;
  final String suggestedTitle;
  final String polishedDescription;
  final List<String> matchedSignals;
  final List<MapEntry<ComplaintCategory, int>> topProbabilities;
  final String modelSummary;

  String get slaLabel => isUrgent ? 'Priority SLA (${(slaHours / 2).round().clamp(6, 24)} hrs)' : 'Standard SLA ($slaHours hrs)';
  ComplaintCategory get suggestedCategory => category;
  String get assignedDepartment => department;
  String get resolutionSla => slaLabel;
  String get enhancedTitle => suggestedTitle;
  String get enhancedDescription => polishedDescription;
  List<String> get keyIssuesDetected => matchedSignals;
}

/// Conversational message in the unified CivicAI Hub.
class CivicAiMessage {
  const CivicAiMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.analysis,
    this.quickActions = const <String>[],
  });

  final String text;
  final bool isUser;
  final DateTime timestamp;
  final CivicAiAnalysis? analysis;
  final List<String> quickActions;
}

/// Single unified AI brain for CivicConnect.
/// Replaces the previous dual-AI setup (cloud Gemini + separate checker) with one
/// instant, offline-ready, 10,000-sample trained ML intelligence engine.
class CivicAI {
  CivicAI._();
  static final CivicAI instance = CivicAI._();

  Future<void> ensureReady() async {
    await CivicMlEngine.instance.loadModel();
  }

  /// Runs unified complaint classification, urgency detection, department routing,
  /// and professional title/description polishing in < 2 ms offline.
  Future<CivicAiAnalysis> analyze({
    required String description,
    String? title,
    bool hasPhoto = false,
  }) async {
    await ensureReady();
    final rawDesc = description.trim();
    final rawTitle = (title ?? '').trim();
    final inputText = rawDesc.isNotEmpty ? rawDesc : (rawTitle.isNotEmpty ? rawTitle : 'Municipal civic issue');

    final pred = CivicMlEngine.instance.predict(inputText, title: rawTitle);

    final sortedProbs = pred.classProbabilities.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top3 = sortedProbs
        .take(3)
        .map((e) => MapEntry(e.key, (e.value * 100).round().clamp(1, 99)))
        .toList();

    final suggestedTitle = rawTitle.length >= 6
        ? _capitalize(rawTitle)
        : _buildSmartTitle(pred.category, inputText, pred.isUrgent);

    final polishedDescription = _polishDescription(
      inputText,
      pred.category,
      pred.assignedDepartment,
      pred.isUrgent,
      hasPhoto,
    );

    return CivicAiAnalysis(
      category: pred.category,
      confidencePercent: pred.confidencePercent,
      isUrgent: pred.isUrgent,
      urgencyReason: pred.urgencyReason,
      department: pred.assignedDepartment,
      slaHours: pred.slaHours,
      suggestedTitle: suggestedTitle,
      polishedDescription: polishedDescription,
      matchedSignals: pred.keyMatchedFeatures,
      topProbabilities: top3,
      modelSummary: pred.modelUsed,
    );
  }

  /// Handles conversational citizen queries using the same unified CivicAI brain.
  Future<CivicAiMessage> chat(String userInput) async {
    await ensureReady();
    final q = userInput.trim();
    final lower = q.toLowerCase();

    if (lower.contains('helpline') ||
        lower.contains('emergency number') ||
        lower.contains('police') ||
        lower.contains('ambulance')) {
      return CivicAiMessage(
        text: 'Indian Civic & Emergency Helplines:\n\n'
            '• National Emergency: 112\n'
            '• Police: 100  |  Fire: 101  |  Ambulance: 108\n'
            '• Municipal Water / Drainage: 1916\n'
            '• Women Helpline: 1091  |  Childline: 1098\n\n'
            'You can also describe any civic issue here and I will classify it and route it to the right department.',
        isUser: false,
        timestamp: DateTime.now(),
        quickActions: const [
          'Big pothole near bus stand',
          'Drinking water pipe burst',
          'How do I track my ticket?',
        ],
      );
    }

    if (lower.contains('track') || lower.contains('status') || lower.contains('receipt')) {
      return CivicAiMessage(
        text: 'Tracking Your Complaint:\n\n'
            '1. Open the "My Reports" tab to view all your saved & live tickets.\n'
            '2. After raising a complaint, you receive an Official E-Ticket Receipt with your Tracking ID.\n'
            '3. Tap "Track Live Status on Web Portal" or paste your Tracking ID into the CivicConnect website sidebar ("Track by ID") to see all 4 stages: Registered → Assigned → In Progress → Resolved.',
        isUser: false,
        timestamp: DateTime.now(),
        quickActions: const [
          'Garbage overflowing for 3 days',
          'Street light off on main road',
          'Emergency Helplines',
        ],
      );
    }

    final analysis = await analyze(description: q);
    final urgencyLine = analysis.isUrgent
        ? 'Priority Escalation: URGENT (${analysis.urgencyReason})'
        : 'Queue Priority: Standard municipal dispatch';

    return CivicAiMessage(
      text: 'I analyzed your report using CivicAI v5.0:\n\n'
          '• Category: ${analysis.category.displayName} (${analysis.confidencePercent}% confidence)\n'
          '• Department: ${analysis.department}\n'
          '• ${analysis.slaLabel}\n'
          '• $urgencyLine\n\n'
          'Tap "File This Complaint" below to submit it with your GPS location and photo.',
      isUser: false,
      timestamp: DateTime.now(),
      analysis: analysis,
      quickActions: const [
        'Emergency Helplines',
        'How do I track my ticket?',
      ],
    );
  }

  static String _capitalize(String s) {
    if (s.isEmpty) return s;
    return '${s[0].toUpperCase()}${s.substring(1)}';
  }

  static String _buildSmartTitle(ComplaintCategory cat, String text, bool urgent) {
    final prefix = urgent ? 'Urgent: ' : '';
    final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.length <= 58) return '$prefix${_capitalize(clean)}';
    switch (cat) {
      case ComplaintCategory.roadPothole:
        return '${prefix}Road Pothole & Surface Damage';
      case ComplaintCategory.garbage:
        return '${prefix}Garbage & Waste Accumulation';
      case ComplaintCategory.waterSupply:
        return '${prefix}Municipal Water Supply Issue';
      case ComplaintCategory.drainage:
        return '${prefix}Blocked Drainage / Sewage Overflow';
      case ComplaintCategory.streetLight:
        return '${prefix}Street Light Outage / Electrical Fault';
      case ComplaintCategory.traffic:
        return '${prefix}Traffic Signal / Road Safety Hazard';
      case ComplaintCategory.other:
        return '${prefix}Municipal Civic Grievance';
    }
  }

  static String _polishDescription(
    String text,
    ComplaintCategory cat,
    String dept,
    bool urgent,
    bool hasPhoto,
  ) {
    final base = _capitalize(text.replaceAll(RegExp(r'\s+'), ' ').trim());
    final endsWithPunct = base.endsWith('.') || base.endsWith('!') || base.endsWith('?');
    final formatted = endsWithPunct ? base : '$base.';
    final evidenceNote = hasPhoto ? ' Geotagged photo evidence is attached.' : '';
    final actionNote = urgent
        ? ' Immediate inspection by $dept is requested due to public safety risk.'
        : ' Kindly assign $dept for timely resolution.';
    return '$formatted$evidenceNote$actionNote';
  }

  /// AI/ML Module Stage: Duplicate Detection combining GPS Haversine proximity (<= 150m),
  /// category alignment, and Jaccard token similarity.
  CivicDuplicateMatch? detectDuplicate({
    required String description,
    required ComplaintCategory category,
    required List<Complaint> existing,
    double? latitude,
    double? longitude,
  }) {
    CivicDuplicateMatch? best;

    for (final item in existing) {
      if (item.status == ComplaintStatus.resolved ||
          item.status == ComplaintStatus.closed ||
          item.status == ComplaintStatus.rejected) {
        continue;
      }

      final sameCategory = item.category == category;
      final textSim = _jaccardSimilarity(description, '${item.title} ${item.description}');

      int? dist;
      if (latitude != null &&
          longitude != null &&
          item.latitude != null &&
          item.longitude != null) {
        dist = _haversineMeters(latitude, longitude, item.latitude!, item.longitude!).round();
      }

      final nearByGps = dist != null && dist <= 150;
      double score = 0;
      String reason = '';

      if (sameCategory && nearByGps && textSim >= 0.2) {
        score = (0.55 + textSim * 0.45).clamp(0.0, 0.99);
        reason = 'Same category within ${dist}m GPS (${(score * 100).round()}% match)';
      } else if (sameCategory && textSim >= 0.35) {
        score = (0.45 + textSim * 0.5).clamp(0.0, 0.95);
        reason = 'Similar active complaint (${(score * 100).round()}% match)';
      } else if (sameCategory && nearByGps) {
        score = 0.72;
        reason = 'Active ${category.displayName} ticket only ${dist}m away';
      }

      if (score > 0 && (best == null || score > best.score)) {
        best = CivicDuplicateMatch(
          complaintId: item.id,
          title: item.title,
          score: double.parse(score.toStringAsFixed(2)),
          distanceMeters: dist,
          reason: reason,
        );
      }
    }

    return best;
  }

  static double _haversineMeters(double lat1, double lon1, double lat2, double lon2) {
    const double r = 6371000.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLon = (lon2 - lon1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return 2 * r * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static Set<String> _tokenize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length >= 3)
        .toSet();
  }

  static double _jaccardSimilarity(String a, String b) {
    final setA = _tokenize(a);
    final setB = _tokenize(b);
    if (setA.isEmpty || setB.isEmpty) return 0.0;
    final inter = setA.intersection(setB).length;
    final union = setA.length + setB.length - inter;
    return union == 0 ? 0.0 : inter / union;
  }
}
