import 'package:flutter/material.dart';

class ConfidenceChart extends StatelessWidget {
  final double confidence;

  const ConfidenceChart({
    super.key,
    required this.confidence,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    // Format percentage cleanly (e.g., 2.8% or 95%)
    final pctValue = confidence * 100;
    final formattedPercentage = pctValue < 10.0
        ? '${pctValue.toStringAsFixed(1)}%'
        : '${pctValue.round()}%';
        
    final color = _getConfidenceColor(confidence);
    final label = _getConfidenceLabel(confidence);
    final isLowConfidence = confidence < 0.40;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              formattedPercentage,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withOpacity(0.4)),
              ),
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            // Ensure minimum visual width of 6% so low percentages are clearly visible
            value: confidence.clamp(0.06, 1.0),
            backgroundColor: isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.08),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 10,
          ),
        ),
        if (isLowConfidence) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.withOpacity(0.4)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: Colors.amber, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Low prediction certainty ($formattedPercentage). For better accuracy, capture a clear, close-up photo of a single leaf under good lighting.',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.amber.shade200 : Colors.amber.shade900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Color _getConfidenceColor(double confidence) {
    if (confidence >= 0.70) return const Color(0xFF10B981); // Green
    if (confidence >= 0.40) return Colors.amber.shade700;   // Amber
    return Colors.red.shade400;                             // Red
  }

  String _getConfidenceLabel(double confidence) {
    if (confidence >= 0.70) return 'High Certainty';
    if (confidence >= 0.40) return 'Moderate Certainty';
    return 'Uncertain / Low';
  }
} 