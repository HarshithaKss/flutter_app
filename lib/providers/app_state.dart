import 'package:flutter/foundation.dart';
import '../models/inference_result.dart';

/// Application-level state using ChangeNotifier + Provider.
/// Stores the last 10 classification results in memory.
class AppState extends ChangeNotifier {
  static const int maxHistory = 10;

  final List<ClassificationResult> _history = [];

  // Current inference in progress flag
  bool _isProcessing = false;

  // Last result for quick access
  ClassificationResult? _lastResult;

  List<ClassificationResult> get history => List.unmodifiable(_history);
  bool get isProcessing => _isProcessing;
  ClassificationResult? get lastResult => _lastResult;
  bool get hasHistory => _history.isNotEmpty;

  /// Add a new result to the front of the history list.
  void addResult(ClassificationResult result) {
    _lastResult = result;
    _history.insert(0, result);
    if (_history.length > maxHistory) {
      _history.removeLast();
    }
    notifyListeners();
  }

  void setProcessing(bool value) {
    _isProcessing = value;
    notifyListeners();
  }

  void clearHistory() {
    _history.clear();
    notifyListeners();
  }
}
