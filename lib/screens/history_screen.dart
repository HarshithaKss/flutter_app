import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../models/inference_result.dart';
import '../providers/app_state.dart';
import '../theme/one_ui_theme.dart';
import 'result_screen.dart';

/// History screen — last 10 classifications with thumbnail, class, confidence, time.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OneUITheme.background,
      appBar: AppBar(
        backgroundColor: OneUITheme.background,
        title: const Text('History'),
        actions: [
          Consumer<AppState>(
            builder: (ctx, state, _) {
              if (!state.hasHistory) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.delete_outline, color: OneUITheme.error),
                onPressed: () => _confirmClear(context, state),
                tooltip: 'Clear History',
              );
            },
          ),
        ],
      ),
      body: Consumer<AppState>(
        builder: (ctx, state, _) {
          if (!state.hasHistory) {
            return _buildEmptyState(context);
          }
          return _buildHistoryList(context, state.history);
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: OneUITheme.surfaceVariant,
              shape: BoxShape.circle,
              border: Border.all(color: OneUITheme.divider),
            ),
            child: const Icon(
              Icons.history,
              size: 44,
              color: OneUITheme.textTertiary,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'No Classifications Yet',
            style: TextStyle(
              color: OneUITheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Scan a document to see results here',
            style: TextStyle(color: OneUITheme.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: OneUITheme.primaryBlue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: OneUITheme.primaryBlue.withValues(alpha: 0.3)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.camera_alt, color: OneUITheme.primaryBlue, size: 16),
                SizedBox(width: 8),
                Text(
                  'Use Camera tab to classify',
                  style: TextStyle(
                    color: OneUITheme.primaryBlue,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryList(
      BuildContext context, List<ClassificationResult> history) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: history.length,
      itemBuilder: (ctx, index) {
        final result = history[index];
        return _buildHistoryCard(context, result, index);
      },
    );
  }

  Widget _buildHistoryCard(
      BuildContext context, ClassificationResult result, int index) {
    final confColor = OneUITheme.confidenceColor(result.topConfidence);
    final topScore = result.allScores.firstWhere(
      (s) => s.className == result.topClass,
      orElse: () => result.allScores.first,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder: (c, a, s) => ResultScreen(result: result),
            transitionsBuilder: (c, a, s, child) => FadeTransition(
              opacity: a,
              child: child,
            ),
            transitionDuration: const Duration(milliseconds: 250),
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: OneUITheme.cardBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: OneUITheme.divider),
          ),
          child: Row(
            children: [
              // Thumbnail
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                ),
                child: SizedBox(
                  width: 88,
                  height: 88,
                  child: result.thumbnailBytes != null
                      ? Image.memory(
                          result.thumbnailBytes!,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          color: OneUITheme.surfaceVariant,
                          child: Icon(
                            topScore.icon,
                            color: OneUITheme.textTertiary,
                            size: 32,
                          ),
                        ),
                ),
              ),

              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(topScore.icon, color: confColor, size: 14),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              topScore.displayName,
                              style: const TextStyle(
                                color: OneUITheme.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Confidence bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: result.topConfidence,
                          backgroundColor: OneUITheme.divider,
                          valueColor: AlwaysStoppedAnimation(confColor),
                          minHeight: 4,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            '${(result.topConfidence * 100).toStringAsFixed(1)}%',
                            style: TextStyle(
                              color: confColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          const Icon(Icons.timer_outlined,
                              size: 11, color: OneUITheme.textTertiary),
                          const SizedBox(width: 4),
                          Text(
                            '${result.inferenceTimeMs}ms',
                            style: const TextStyle(
                              color: OneUITheme.textTertiary,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.schedule,
                              size: 11, color: OneUITheme.textTertiary),
                          const SizedBox(width: 4),
                          Text(
                            _formatTime(result.timestamp),
                            style: const TextStyle(
                              color: OneUITheme.textTertiary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Arrow
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: Icon(
                  Icons.chevron_right,
                  color: OneUITheme.textTertiary,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('MMM d').format(dt);
  }

  void _confirmClear(BuildContext context, AppState state) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: OneUITheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Clear History', style: TextStyle(color: OneUITheme.textPrimary)),
        content: const Text(
          'Are you sure you want to clear all classification history?',
          style: TextStyle(color: OneUITheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: OneUITheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              state.clearHistory();
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: OneUITheme.error),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }
}
