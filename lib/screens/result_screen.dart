import 'package:flutter/material.dart';

import '../models/inference_result.dart';
import '../theme/one_ui_theme.dart';

/// Result screen showing classification output, top-3, full scores, and device stats.
class ResultScreen extends StatefulWidget {
  final ClassificationResult result;

  const ResultScreen({super.key, required this.result});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<double> _slideAnim;
  bool _showAllScores = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<double>(begin: 30, end: 0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final top3 = result.topN(3);
    final confColor = OneUITheme.confidenceColor(result.topConfidence);

    return Scaffold(
      backgroundColor: OneUITheme.background,
      body: AnimatedBuilder(
        animation: _animController,
        builder: (ctx, child) {
          return Opacity(
            opacity: _fadeAnim.value,
            child: Transform.translate(
              offset: Offset(0, _slideAnim.value),
              child: child,
            ),
          );
        },
        child: CustomScrollView(
          slivers: [
            // ── App Bar ──────────────────────────────────────────────────
            SliverAppBar(
              backgroundColor: OneUITheme.background,
              expandedHeight: 280,
              pinned: true,
              leading: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: OneUITheme.glassFill,
                    shape: BoxShape.circle,
                    border: Border.all(color: OneUITheme.glassBorder),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new, size: 16, color: Colors.white),
                ),
                onPressed: () => Navigator.pop(context),
              ),
              actions: [
                IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: OneUITheme.glassFill,
                      shape: BoxShape.circle,
                      border: Border.all(color: OneUITheme.glassBorder),
                    ),
                    child: const Icon(Icons.info_outline, size: 16, color: Colors.white),
                  ),
                  onPressed: () => _showDeviceStats(context),
                  tooltip: 'Device Stats',
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: _buildImageHeader(result, confColor),
              ),
              title: const Text(
                'Result',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),

            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),

                  // ── Top Prediction Card ─────────────────────────────────
                  _buildTopPredictionCard(result, confColor),

                  const SizedBox(height: 12),

                  // ── Inference Stats Row ─────────────────────────────────
                  _buildStatsRow(result),

                  const SizedBox(height: 20),

                  // ── Top 3 Section ───────────────────────────────────────
                  _buildSectionHeader('Top 3 Predictions'),
                  ...top3.asMap().entries.map(
                    (entry) => _buildPredictionBar(
                      entry.value,
                      rank: entry.key + 1,
                      isTop: entry.key == 0,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── All 9 Classes Expandable ────────────────────────────
                  _buildExpandableAllScores(result),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),

      // ── Bottom Action Bar ───────────────────────────────────────────────
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildImageHeader(ClassificationResult result, Color confColor) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Thumbnail or placeholder
        if (result.thumbnailBytes != null)
          Image.memory(
            result.thumbnailBytes!,
            fit: BoxFit.cover,
          )
        else
          Container(
            color: OneUITheme.surface,
            child: const Icon(Icons.image_not_supported, size: 64, color: OneUITheme.textTertiary),
          ),

        // Gradient overlay
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.3),
                OneUITheme.background,
              ],
              stops: const [0.4, 1.0],
            ),
          ),
        ),

        // Confidence badge top-right
        Positioned(
          bottom: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: confColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: confColor.withValues(alpha: 0.6)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified, size: 14, color: confColor),
                const SizedBox(width: 6),
                Text(
                  '${(result.topConfidence * 100).toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: confColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopPredictionCard(ClassificationResult result, Color confColor) {
    final score = result.allScores.firstWhere(
      (s) => s.className == result.topClass,
      orElse: () => result.allScores.first,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: OneUITheme.cardBackground,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: confColor.withValues(alpha: 0.3)),
          boxShadow: [
            BoxShadow(
              color: confColor.withValues(alpha: 0.08),
              blurRadius: 20,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Row(
          children: [
            // Class Icon
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [confColor.withValues(alpha: 0.2), confColor.withValues(alpha: 0.05)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: confColor.withValues(alpha: 0.3)),
              ),
              child: Icon(score.icon, color: confColor, size: 30),
            ),
            const SizedBox(width: 16),

            // Class info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    score.displayName,
                    style: const TextStyle(
                      color: OneUITheme.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Predicted Class',
                    style: TextStyle(
                      color: OneUITheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Confidence Bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: result.topConfidence),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      builder: (ctx, value, _) => LinearProgressIndicator(
                        value: value,
                        backgroundColor: OneUITheme.divider,
                        valueColor: AlwaysStoppedAnimation(confColor),
                        minHeight: 6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow(ClassificationResult result) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _buildStatChip(
            icon: Icons.timer_outlined,
            label: '${result.inferenceTimeMs} ms',
            subtitle: 'Inference Time',
            color: OneUITheme.accentBlue,
          ),
          const SizedBox(width: 12),
          _buildStatChip(
            icon: Icons.memory,
            label: 'On-Device',
            subtitle: 'CPU Inference',
            color: OneUITheme.success,
          ),
          const SizedBox(width: 12),
          _buildStatChip(
            icon: Icons.storage_outlined,
            label: '2.7 MB',
            subtitle: 'Model Size',
            color: OneUITheme.warning,
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip({
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: OneUITheme.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: OneUITheme.divider),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                color: OneUITheme.textTertiary,
                fontSize: 9,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Text(
        title,
        style: const TextStyle(
          color: OneUITheme.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildPredictionBar(ClassScore score, {required int rank, bool isTop = false}) {
    final barColor = isTop
        ? OneUITheme.primaryBlue
        : rank == 2
            ? OneUITheme.accentBlue
            : OneUITheme.textTertiary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isTop
              ? OneUITheme.primaryBlue.withValues(alpha: 0.08)
              : OneUITheme.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isTop
                ? OneUITheme.primaryBlue.withValues(alpha: 0.4)
                : OneUITheme.divider,
          ),
        ),
        child: Row(
          children: [
            // Rank badge
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: barColor.withValues(alpha: 0.15),
                border: Border.all(color: barColor.withValues(alpha: 0.5)),
              ),
              child: Center(
                child: Text(
                  '#$rank',
                  style: TextStyle(
                    color: barColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),

            Icon(score.icon, color: barColor, size: 18),
            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        score.displayName,
                        style: TextStyle(
                          color: isTop ? OneUITheme.textPrimary : OneUITheme.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${(score.confidence * 100).toStringAsFixed(1)}%',
                        style: TextStyle(
                          color: barColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: score.confidence),
                    duration: Duration(milliseconds: 600 + (rank * 100)),
                    curve: Curves.easeOutCubic,
                    builder: (ctx, val, _) => ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: val,
                        backgroundColor: OneUITheme.divider,
                        valueColor: AlwaysStoppedAnimation(barColor),
                        minHeight: 4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpandableAllScores(ClassificationResult result) {
    final sorted = result.topN(9);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // Expand/collapse button
          GestureDetector(
            onTap: () => setState(() => _showAllScores = !_showAllScores),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: OneUITheme.surfaceVariant,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: OneUITheme.divider),
              ),
              child: Row(
                children: [
                  const Icon(Icons.analytics_outlined, color: OneUITheme.accentBlue, size: 18),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'All 9 Class Scores',
                      style: TextStyle(
                        color: OneUITheme.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _showAllScores ? 0.5 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: const Icon(
                      Icons.keyboard_arrow_down,
                      color: OneUITheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Expandable scores list
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _showAllScores
                ? Padding(
                    key: const ValueKey('expanded'),
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      decoration: BoxDecoration(
                        color: OneUITheme.cardBackground,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: OneUITheme.divider),
                      ),
                      child: Column(
                        children: sorted.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final s = entry.value;
                          final isLast = idx == sorted.length - 1;
                          return Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 22,
                                      child: Text(
                                        '${idx + 1}',
                                        style: const TextStyle(
                                          color: OneUITheme.textTertiary,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Icon(s.icon, color: OneUITheme.textSecondary, size: 16),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        s.displayName,
                                        style: const TextStyle(
                                          color: OneUITheme.textPrimary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 100,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '${(s.confidence * 100).toStringAsFixed(2)}%',
                                            style: TextStyle(
                                              color: OneUITheme.confidenceColor(s.confidence),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          TweenAnimationBuilder<double>(
                                            tween: Tween(begin: 0, end: s.confidence),
                                            duration: Duration(milliseconds: 400 + (idx * 60)),
                                            curve: Curves.easeOut,
                                            builder: (ctx, val, _) => ClipRRect(
                                              borderRadius: BorderRadius.circular(2),
                                              child: LinearProgressIndicator(
                                                value: val,
                                                backgroundColor: OneUITheme.divider,
                                                valueColor: AlwaysStoppedAnimation(
                                                  OneUITheme.confidenceColor(s.confidence),
                                                ),
                                                minHeight: 3,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!isLast)
                                const Divider(
                                  height: 1,
                                  color: OneUITheme.divider,
                                  indent: 14,
                                  endIndent: 14,
                                ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('collapsed')),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).padding.bottom + 12,
        top: 12,
      ),
      decoration: const BoxDecoration(
        color: OneUITheme.surface,
        border: Border(top: BorderSide(color: OneUITheme.divider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _showDeviceStats(context),
              icon: const Icon(Icons.developer_board, size: 16),
              label: const Text('Device Stats'),
              style: OutlinedButton.styleFrom(
                foregroundColor: OneUITheme.accentBlue,
                side: const BorderSide(color: OneUITheme.primaryBlue),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.camera_alt, size: 16),
              label: const Text('Scan Again'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeviceStats(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _DeviceStatsSheet(inferenceTimeMs: widget.result.inferenceTimeMs),
    );
  }
}

/// Bottom sheet showing device and model statistics.
class _DeviceStatsSheet extends StatelessWidget {
  final int inferenceTimeMs;

  const _DeviceStatsSheet({required this.inferenceTimeMs});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: OneUITheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: OneUITheme.divider),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 8, 24, MediaQuery.of(context).padding.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: OneUITheme.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: OneUITheme.primaryBlue.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.developer_board, color: OneUITheme.primaryBlue, size: 22),
                ),
                const SizedBox(width: 14),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Device Statistics',
                      style: TextStyle(
                        color: OneUITheme.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'On-device inference details',
                      style: TextStyle(
                        color: OneUITheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),

            _statRow(Icons.memory, 'Inference Device', 'CPU', OneUITheme.success),
            const Divider(color: OneUITheme.divider, height: 24),
            _statRow(Icons.smart_toy_outlined, 'Model Name', 'MobileNetV2 QAD INT8', OneUITheme.accentBlue),
            const Divider(color: OneUITheme.divider, height: 24),
            _statRow(Icons.storage, 'Model Size', '2.7 MB', OneUITheme.warning),
            const Divider(color: OneUITheme.divider, height: 24),
            _statRow(Icons.timer_outlined, 'Inference Time', '$inferenceTimeMs ms', OneUITheme.primaryBlue),
            const Divider(color: OneUITheme.divider, height: 24),
            _statRow(Icons.bolt, 'Battery Impact', 'Low', OneUITheme.success),
            const Divider(color: OneUITheme.divider, height: 24),
            _statRow(Icons.wifi_off, 'Network', 'Offline / No Internet', OneUITheme.success),
            const Divider(color: OneUITheme.divider, height: 24),
            _statRow(Icons.category_outlined, 'Output Classes', '9 Document Types', OneUITheme.accentBlue),

            const SizedBox(height: 20),

            // INT8 chip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    OneUITheme.primaryBlue.withValues(alpha: 0.15),
                    OneUITheme.primaryBlue.withValues(alpha: 0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: OneUITheme.primaryBlue.withValues(alpha: 0.3)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.verified_user, color: OneUITheme.primaryBlue, size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Samsung PRISM — Fully on-device, INT8 quantized, no server required.',
                      style: TextStyle(
                        color: OneUITheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statRow(IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: OneUITheme.textSecondary, fontSize: 13),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: OneUITheme.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
