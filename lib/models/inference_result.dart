import 'dart:typed_data';
import 'package:flutter/material.dart';

/// Holds the result of a single TFLite document classification inference.
class ClassificationResult {
  final String topClass;
  final double topConfidence;
  final int inferenceTimeMs;
  final List<ClassScore> allScores;
  final Uint8List? thumbnailBytes;
  final DateTime timestamp;

  const ClassificationResult({
    required this.topClass,
    required this.topConfidence,
    required this.inferenceTimeMs,
    required this.allScores,
    this.thumbnailBytes,
    required this.timestamp,
  });

  /// Returns the top N predictions sorted by confidence descending.
  List<ClassScore> topN(int n) {
    final sorted = List<ClassScore>.from(allScores)
      ..sort((a, b) => b.confidence.compareTo(a.confidence));
    return sorted.take(n).toList();
  }
}

/// Score for a single classification class.
class ClassScore {
  final String className;
  final double confidence;
  final IconData icon;

  const ClassScore({
    required this.className,
    required this.confidence,
    required this.icon,
  });

  /// User-friendly display name.
  String get displayName {
    switch (className) {
      case 'Magazine Cover':
        return 'Magazine Cover';
      case 'Movie Poster':
        return 'Movie Poster';
      case 'book':
        return 'Book';
      case 'business_cards':
        return 'Business Card';
      case 'direction_traffic_signs':
        return 'Traffic Sign';
      case 'government_ids':
        return 'Government ID';
      case 'maps':
        return 'Map';
      case 'menu':
        return 'Menu';
      case 'newspaper':
        return 'Newspaper';
      default:
        return className;
    }
  }
}

/// Maps class names to appropriate icons.
IconData classIcon(String className) {
  switch (className) {
    case 'Magazine Cover':
      return Icons.auto_stories;
    case 'Movie Poster':
      return Icons.local_movies;
    case 'book':
      return Icons.menu_book;
    case 'business_cards':
      return Icons.contact_page;
    case 'direction_traffic_signs':
      return Icons.traffic;
    case 'government_ids':
      return Icons.badge;
    case 'maps':
      return Icons.map;
    case 'menu':
      return Icons.restaurant_menu;
    case 'newspaper':
      return Icons.newspaper;
    default:
      return Icons.description;
  }
}
