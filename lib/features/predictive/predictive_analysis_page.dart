import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../providers/predictive_provider.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Colour helpers
// ─────────────────────────────────────────────────────────────────────────────

Color _hexColor(String hex) {
  final h = hex.replaceAll('#', '');
  return Color(int.parse('FF$h', radix: 16));
}

// ─────────────────────────────────────────────────────────────────────────────
// Page
// ─────────────────────────────────────────────────────────────────────────────

class PredictiveAnalysisPage extends ConsumerStatefulWidget {
  const PredictiveAnalysisPage({super.key});

  @override
  ConsumerState<PredictiveAnalysisPage> createState() =>
      _PredictiveAnalysisPageState();
}

class _PredictiveAnalysisPageState
    extends ConsumerState<PredictiveAnalysisPage> {
  static const _bg = Color(0xFFF8FAFC);

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(predictiveProvider.notifier).load());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(predictiveProvider);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Predictive Analysis',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1E293B),
          ),
        ),
        centerTitle: true,
        actions: [
          if (!state.isLoading)
            IconButton(
              icon: const Icon(Icons.refresh_rounded,
                  color: Color(0xFF8B5CF6)),
              onPressed: () =>
                  ref.read(predictiveProvider.notifier).refresh(),
            ),
        ],
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(PredictiveState state) {
    if (state.isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              valueColor:
                  AlwaysStoppedAnimation<Color>(Color(0xFF8B5CF6)),
            ),
            SizedBox(height: 16),
            Text('Running ML models\u2026',
                style: TextStyle(color: Color(0xFF94A3B8), fontSize: 14)),
          ],
        ),
      );
    }

    if (state.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded,
                  color: Color(0xFFEF4444), size: 48),
              const SizedBox(height: 16),
              Text('Failed to load analysis',
                  style: GoogleFonts.poppins(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(state.error!,
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: const Color(0xFF94A3B8)),
                  textAlign: TextAlign.center),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () =>
                    ref.read(predictiveProvider.notifier).refresh(),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8B5CF6),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (state.data == null) {
      return const Center(child: Text('No data yet'));
    }

    final d = state.data!;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Info banner
          _InfoBanner(daysAnalyzed: d.daysAnalyzed),
          const SizedBox(height: 20),

          // A. Sleep Risk
          _SectionHeader(
            icon: Icons.health_and_safety_rounded,
            title: 'A. Sleep Burnout Risk',
            subtitle: 'Logistic Regression · last 30 days',
            color: const Color(0xFF8B5CF6),
          ),
          const SizedBox(height: 12),
          _SleepRiskCard(data: d.sleepRisk),
          const SizedBox(height: 28),

          // B. Sleep Pattern Clusters
          _SectionHeader(
            icon: Icons.scatter_plot_rounded,
            title: 'B. Sleep Pattern Clusters',
            subtitle: 'K-Means · Bed Time vs Sleep Hours',
            color: const Color(0xFF6366F1),
          ),
          const SizedBox(height: 12),
          _SleepClusterCard(data: d.sleepClusters),
          const SizedBox(height: 28),

          // C. Hydration Behavior
          _SectionHeader(
            icon: Icons.water_drop_rounded,
            title: 'C. Hydration Behaviour',
            subtitle: 'K-Means · Intake timing & volume',
            color: const Color(0xFF3B82F6),
          ),
          const SizedBox(height: 12),
          _HydrationClusterCard(data: d.hydrationClusters),
          const SizedBox(height: 28),

          // D. Weight Projection
          _SectionHeader(
            icon: Icons.show_chart_rounded,
            title: 'D. Weight Projection',
            subtitle: 'Calorie deficit model · 7-day forecast',
            color: const Color(0xFF10B981),
          ),
          const SizedBox(height: 12),
          _WeightProjectionCard(data: d.weightProjection),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared layout helpers
// ─────────────────────────────────────────────────────────────────────────────

class _InfoBanner extends StatelessWidget {
  final int daysAnalyzed;
  const _InfoBanner({required this.daysAnalyzed});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4F46E5), Color(0xFF8B5CF6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.psychology_rounded,
                color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ML-Powered Insights',
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15)),
                Text(
                  'Trained on $daysAnalyzed logged day${daysAnalyzed == 1 ? '' : 's'} of real health data',
                  style: GoogleFonts.poppins(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  const _SectionHeader(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1E293B))),
            Text(subtitle,
                style: GoogleFonts.poppins(
                    fontSize: 11, color: const Color(0xFF94A3B8))),
          ],
        ),
      ],
    );
  }
}

Widget _chartCard({required Widget child, double? height}) => Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );

// ─────────────────────────────────────────────────────────────────────────────
// A. Sleep Risk Gauge
// ─────────────────────────────────────────────────────────────────────────────

class _SleepRiskCard extends StatelessWidget {
  final SleepRiskData data;
  const _SleepRiskCard({required this.data});

  Color get _gaugeColor {
    switch (data.riskLevel) {
      case 'high':
        return const Color(0xFFEF4444);
      case 'moderate':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF22C55E);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (data.message != null && data.riskLabel == 'No Data') {
      return _chartCard(
          child: Center(
              child: Text(data.message!,
                  style: GoogleFonts.poppins(
                      color: const Color(0xFF94A3B8), fontSize: 13),
                  textAlign: TextAlign.center)));
    }

    return _chartCard(
      child: Column(
        children: [
          // Gauge
          SizedBox(
            height: 180,
            child: CustomPaint(
              painter: _GaugePainter(
                value: data.riskPercent / 100,
                trackColor: const Color(0xFFF1F5F9),
                fillColor: _gaugeColor,
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${data.riskPercent.toStringAsFixed(1)}%',
                        style: GoogleFonts.poppins(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: _gaugeColor,
                        ),
                      ),
                      Text(
                        '${data.riskLabel} Risk',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Risk label bar
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RiskBadge(label: 'Low', color: const Color(0xFF22C55E),
                  active: data.riskLevel == 'low'),
              const SizedBox(width: 8),
              _RiskBadge(label: 'Moderate', color: const Color(0xFFF59E0B),
                  active: data.riskLevel == 'moderate'),
              const SizedBox(width: 8),
              _RiskBadge(label: 'High', color: const Color(0xFFEF4444),
                  active: data.riskLevel == 'high'),
            ],
          ),
          const SizedBox(height: 16),
          // Feature pills
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _FeaturePill(label: 'Avg 3-day',
                  value: '${data.avgSleep3d.toStringAsFixed(1)}h'),
              _FeaturePill(label: 'Std Dev',
                  value: '${data.stdDev.toStringAsFixed(2)}h'),
              _FeaturePill(
                  label: 'Cum. Deficit',
                  value: '${data.cumDeficit >= 0 ? '+' : ''}${data.cumDeficit.toStringAsFixed(1)}h'),
            ],
          ),
        ],
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double value;         // 0.0 – 1.0
  final Color trackColor;
  final Color fillColor;
  const _GaugePainter(
      {required this.value,
      required this.trackColor,
      required this.fillColor});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.75;
    final r  = math.min(cx, cy) * 0.80;
    const startAngle = math.pi;           // 180°  (left)
    const sweepAngle = math.pi;           // half circle

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);

    canvas.drawArc(rect, startAngle, sweepAngle, false, trackPaint);
    canvas.drawArc(rect, startAngle, sweepAngle * value.clamp(0, 1),
        false, fillPaint);

    // Needle
    final angle = math.pi + sweepAngle * value.clamp(0, 1);
    final nx    = cx + r * math.cos(angle);
    final ny    = cy + r * math.sin(angle);
    final needlePaint = Paint()
      ..color = fillColor
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx, cy), Offset(nx, ny), needlePaint);
    canvas.drawCircle(Offset(cx, cy), 6, Paint()..color = fillColor);
  }

  @override
  bool shouldRepaint(_GaugePainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.fillColor != fillColor;
}

class _RiskBadge extends StatelessWidget {
  final String label;
  final Color color;
  final bool active;
  const _RiskBadge(
      {required this.label, required this.color, required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: active ? color.withValues(alpha: 0.15) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: active ? color : Colors.transparent, width: 1.5),
      ),
      child: Text(label,
          style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: active ? FontWeight.bold : FontWeight.w500,
              color: active ? color : const Color(0xFF94A3B8))),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  final String label;
  final String value;
  const _FeaturePill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E293B))),
        Text(label,
            style: GoogleFonts.poppins(
                fontSize: 11, color: const Color(0xFF94A3B8))),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// B. Sleep Pattern Scatter
// ─────────────────────────────────────────────────────────────────────────────

class _SleepClusterCard extends StatelessWidget {
  final SleepClusterData data;
  const _SleepClusterCard({required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.points.length < 2 || data.message != null) {
      return _chartCard(
          child: Center(
              child: Text(
                  data.message ??
                      'Log more sleep days with bed time to see clusters',
                  style: GoogleFonts.poppins(
                      color: const Color(0xFF94A3B8), fontSize: 13),
                  textAlign: TextAlign.center)));
    }

    final spots = data.points.map((p) {
      final color = _hexColor(p.clusterColor);
      return ScatterSpot(
        p.bedTimeFrac,
        p.sleepHours,
        dotPainter: FlDotCirclePainter(
          radius: 8,
          color: color.withValues(alpha: 0.85),
          strokeColor: color,
          strokeWidth: 1.5,
        ),
      );
    }).toList();

    // x-axis: bed time 20-26 (wraps past midnight), y: 0-12 hours
    final allX = data.points.map((p) => p.bedTimeFrac).toList();
    final minX = (allX.reduce(math.min) - 0.5).clamp(18.0, 24.0);
    final maxX = (allX.reduce(math.max) + 0.5).clamp(22.0, 28.0);

    return Column(
      children: [
        _chartCard(
          height: 260,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bed Time vs Sleep Hours',
                  style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1E293B))),
              const SizedBox(height: 4),
              Text('Each dot = one logged day',
                  style: GoogleFonts.poppins(
                      fontSize: 11, color: const Color(0xFF94A3B8))),
              const SizedBox(height: 12),
              Expanded(
                child: ScatterChart(
                  ScatterChartData(
                    scatterSpots: spots,
                    minX: minX,
                    maxX: maxX,
                    minY: 0,
                    maxY: 12,
                    borderData: FlBorderData(
                        border: Border.all(
                            color: const Color(0xFFE2E8F0))),
                    gridData: FlGridData(
                      show: true,
                      drawHorizontalLine: true,
                      drawVerticalLine: true,
                      getDrawingHorizontalLine: (_) => FlLine(
                          color: const Color(0xFFF1F5F9), strokeWidth: 1),
                      getDrawingVerticalLine: (_) => FlLine(
                          color: const Color(0xFFF1F5F9), strokeWidth: 1),
                    ),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        axisNameWidget: Text('Sleep hrs',
                            style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: const Color(0xFF94A3B8))),
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          interval: 2,
                          getTitlesWidget: (v, _) => Text(
                              '${v.toInt()}h',
                              style: GoogleFonts.poppins(
                                  fontSize: 9,
                                  color: const Color(0xFF94A3B8))),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        axisNameWidget: Text('Bed Time',
                            style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: const Color(0xFF94A3B8))),
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 24,
                          interval: 1,
                          getTitlesWidget: (v, _) {
                            final h = v.toInt() % 24;
                            final p = h < 12 ? 'AM' : 'PM';
                            final h12 = h % 12 == 0 ? 12 : h % 12;
                            return Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text('$h12$p',
                                  style: GoogleFonts.poppins(
                                      fontSize: 9,
                                      color: const Color(0xFF94A3B8))),
                            );
                          },
                        ),
                      ),
                      rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                    ),
                    scatterTouchData: ScatterTouchData(enabled: true),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Legend
        _ClusterLegend(counts: data.clusterCounts, points: data.points),
      ],
    );
  }
}

class _ClusterLegend extends StatelessWidget {
  final Map<String, int> counts;
  final List<ScatterPoint> points;
  const _ClusterLegend({required this.counts, required this.points});

  @override
  Widget build(BuildContext context) {
    // Build unique cluster name → color mapping from points
    final colorMap = <String, String>{};
    for (final p in points) {
      colorMap[p.clusterName] = p.clusterColor;
    }
    final items = counts.entries.toList();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items.map((e) {
        final hex   = colorMap[e.key] ?? '#94A3B8';
        final color = _hexColor(hex);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                  width: 10,
                  height: 10,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text('${e.key}  (${e.value})',
                  style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: color)),
            ],
          ),
        );
      }).toList(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// C. Hydration Cluster Bar Chart
// ─────────────────────────────────────────────────────────────────────────────

class _HydrationClusterCard extends StatelessWidget {
  final HydrationClusterData data;
  const _HydrationClusterCard({required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.clusterCounts.isEmpty || data.message != null) {
      return _chartCard(
          child: Center(
              child: Text(
                  data.message ??
                      'Log more hydration days to see behaviour clusters',
                  style: GoogleFonts.poppins(
                      color: const Color(0xFF94A3B8), fontSize: 13),
                  textAlign: TextAlign.center)));
    }

    final clusterOrder = [
      'Early Hydrator',
      'Consistent Hydrator',
      'Late Hydrator',
      'Under-hydrator',
    ];
    final colorHex = {
      'Early Hydrator':      '#22C55E',
      'Consistent Hydrator': '#3B82F6',
      'Late Hydrator':       '#F59E0B',
      'Under-hydrator':      '#EF4444',
    };

    final entries = clusterOrder
        .where((k) => data.clusterCounts.containsKey(k))
        .map((k) => MapEntry(k, data.clusterCounts[k]!))
        .toList();
    if (entries.isEmpty) {
      // Fallback: use whatever came back
      entries.addAll(data.clusterCounts.entries);
    }
    final maxCount = entries.map((e) => e.value).reduce(math.max).toDouble();

    return _chartCard(
      height: 260,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Daily Hydration Style Distribution',
              style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B))),
          const SizedBox(height: 4),
          Text('Number of days per hydration pattern',
              style: GoogleFonts.poppins(
                  fontSize: 11, color: const Color(0xFF94A3B8))),
          const SizedBox(height: 16),
          Expanded(
            child: BarChart(
              BarChartData(
                maxY: (maxCount + 1),
                minY: 0,
                barGroups: List.generate(entries.length, (i) {
                  final name  = entries[i].key;
                  final count = entries[i].value.toDouble();
                  final color =
                      _hexColor(colorHex[name] ?? '#94A3B8');
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: count,
                        width: 32,
                        borderRadius: BorderRadius.circular(8),
                        color: color,
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: maxCount + 1,
                          color: color.withValues(alpha: 0.08),
                        ),
                      ),
                    ],
                  );
                }),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      interval: 1,
                      getTitlesWidget: (v, _) => Text(
                          v.toInt().toString(),
                          style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: const Color(0xFF94A3B8))),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= entries.length) {
                          return const SizedBox.shrink();
                        }
                        final name = entries[idx].key;
                        final short = name.split(' ').first;
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(short,
                              style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  color: const Color(0xFF64748B))),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (_) => FlLine(
                      color: const Color(0xFFF1F5F9), strokeWidth: 1),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// D. Weight Projection Line Chart
// ─────────────────────────────────────────────────────────────────────────────

class _WeightProjectionCard extends StatelessWidget {
  final WeightProjectionData data;
  const _WeightProjectionCard({required this.data});

  Color get _trendColor {
    switch (data.trend) {
      case 'losing':
        return const Color(0xFF22C55E);
      case 'gaining':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF3B82F6);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (data.points.isEmpty || data.message != null) {
      return _chartCard(
          child: Center(
              child: Text(
                  data.message ??
                      'Log nutrition data to see weight projection',
                  style: GoogleFonts.poppins(
                      color: const Color(0xFF94A3B8), fontSize: 13),
                  textAlign: TextAlign.center)));
    }

    final allWeights = data.points.map((p) => p.weight).toList();
    final minW = allWeights.reduce(math.min) - 0.5;
    final maxW = allWeights.reduce(math.max) + 0.5;

    final spots = List.generate(
      data.points.length,
      (i) => FlSpot(i.toDouble(), data.points[i].weight),
    );

    final changeLabel = data.weeklyChangeKg >= 0
        ? '+${data.weeklyChangeKg.toStringAsFixed(2)} kg'
        : '${data.weeklyChangeKg.toStringAsFixed(2)} kg';
    final trendEmoji = data.trend == 'losing'
        ? '↓'
        : data.trend == 'gaining'
            ? '↑'
            : '→';

    return Column(
      children: [
        // Summary chips
        Row(
          children: [
            _WeightChip(
              label: 'Current',
              value: '${data.currentWeight.toStringAsFixed(1)} kg',
              color: const Color(0xFF6366F1),
            ),
            const SizedBox(width: 10),
            _WeightChip(
              label: 'Weekly $trendEmoji',
              value: changeLabel,
              color: _trendColor,
            ),
            const SizedBox(width: 10),
            _WeightChip(
              label: 'Avg Deficit',
              value: '${data.avgCalorieDeficit.round()} kcal',
              color: const Color(0xFFF59E0B),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _chartCard(
          height: 240,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('7-Day Weight Projection',
                  style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1E293B))),
              const SizedBox(height: 4),
              Text(
                'Estimated from avg calorie balance  ·  '
                '${data.avgCalorieDeficit >= 0 ? 'Deficit' : 'Surplus'}: '
                '${data.avgCalorieDeficit.abs().round()} kcal/day',
                style: GoogleFonts.poppins(
                    fontSize: 11, color: const Color(0xFF94A3B8)),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: LineChart(
                  LineChartData(
                    minY: minW,
                    maxY: maxW,
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: true,
                        curveSmoothness: 0.4,
                        color: _trendColor,
                        barWidth: 2.5,
                        belowBarData: BarAreaData(
                          show: true,
                          color: _trendColor.withValues(alpha: 0.08),
                        ),
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (_, __, ___, ____) =>
                              FlDotCirclePainter(
                            radius: 4,
                            color: Colors.white,
                            strokeColor: _trendColor,
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                    ],
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 44,
                          getTitlesWidget: (v, _) => Text(
                              v.toStringAsFixed(1),
                              style: GoogleFonts.poppins(
                                  fontSize: 9,
                                  color: const Color(0xFF94A3B8))),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 22,
                          interval: 1,
                          getTitlesWidget: (v, _) {
                            final i = v.toInt();
                            if (i < 0 || i >= data.points.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(data.points[i].day,
                                  style: GoogleFonts.poppins(
                                      fontSize: 9,
                                      color: const Color(0xFF94A3B8))),
                            );
                          },
                        ),
                      ),
                      rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) => FlLine(
                          color: const Color(0xFFF1F5F9), strokeWidth: 1),
                    ),
                    borderData: FlBorderData(
                        border: Border.all(
                            color: const Color(0xFFE2E8F0))),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeightChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _WeightChip(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: color.withValues(alpha: 0.3), width: 1),
        ),
        child: Column(
          children: [
            Text(value,
                style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: color)),
            Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 10, color: const Color(0xFF94A3B8))),
          ],
        ),
      ),
    );
  }
}
