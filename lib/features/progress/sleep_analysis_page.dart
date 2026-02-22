import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/analytics_provider.dart';
import 'analytics_data.dart';

class SleepAnalysisPage extends ConsumerWidget {
  const SleepAnalysisPage({super.key});

  static const _green  = Color(0xFF2E7D32);
  static const _surface= Colors.white;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analytics = ref.watch(analyticsProvider).current;
    if (analytics == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: const Center(child: CircularProgressIndicator(color: _green)),
      );
    }
    final n      = analytics.count;
    final labels = analytics.dayLabels;
    final isD = Theme.of(context).brightness == Brightness.dark;
    final bg  = Theme.of(context).scaffoldBackgroundColor;
    final textP = isD ? const Color(0xFFE8F5E9) : const Color(0xFF1B3A1E);
    final textS = isD ? const Color(0xFF8EAD91) : const Color(0xFF546A5A);
    final cardC = isD ? const Color(0xFF1E241E) : Colors.white;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: textP),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Sleep Analysis',
            style: GoogleFonts.poppins(
                fontSize: 20, fontWeight: FontWeight.bold, color: textP)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Summary header ───────────────────────────────────────────
            _SummaryRow(
              cardColor: cardC,
              textP: textP,
              textS: textS,
              items: [
                _SumItem('Avg Sleep', '${analytics.sleepAvgHours.truncate()}h ${((analytics.sleepAvgHours % 1) * 60).round()}m', _green),
                _SumItem('Avg Score', '${analytics.sleepAvgScore.toStringAsFixed(0)}%', _green),
                _SumItem('Goal Days', '${analytics.sleepGoalDays}/$n', analytics.sleepTrendUp ? Colors.green : Colors.red),
                _SumItem('Trend', analytics.sleepTrendUp ? '+ Up' : '- Down', analytics.sleepTrendUp ? Colors.green : Colors.red),
              ],
            ),
            const SizedBox(height: 20),

            // ── A. Weekly Sleep Duration (Bar) ───────────────────────────
            _ChartCard(
              title: 'A. Weekly Sleep Duration',
              subtitle: 'Hours slept per day  |  Target: 8h',
              height: 220,
              cardColor: cardC,
              textP: textP,
              textS: textS,
              child: BarChart(
                BarChartData(
                  maxY: (analytics.sleepHours.fold(0.0, (m, v) => v > m ? v : m) > 10 ? analytics.sleepHours.fold(0.0, (m, v) => v > m ? v : m) + 2 : 11),
                  minY: 0,
                  barGroups: List.generate(n, (i) {
                    final hours = analytics.sleepHours[i];
                    final overTarget = hours >= analytics.sleepTarget;
                    return BarChartGroupData(x: i, barRods: [
                      BarChartRodData(
                        toY: hours,
                        width: 20,
                        borderRadius: BorderRadius.circular(6),
                        color: overTarget ? _green : _green.withOpacity(0.40),
                        rodStackItems: [],
                      ),
                    ]);
                  }),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true, reservedSize: 28,
                        getTitlesWidget: (v, _) => Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(v.toInt() < labels.length ? labels[v.toInt()] : '',
                              style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade600)),
                        ),
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true, reservedSize: 32,
                        getTitlesWidget: (v, _) => Text('${v.toInt()}h',
                            style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey.shade500)),
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(
                    show: true, drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) =>
                        FlLine(color: Colors.grey.shade200, strokeWidth: 1),
                  ),
                  borderData: FlBorderData(show: false),
                  extraLinesData: ExtraLinesData(horizontalLines: [
                    HorizontalLine(y: analytics.sleepTarget, color: _green.withOpacity(0.5),
                        strokeWidth: 1.5, dashArray: [6, 3],
                        label: HorizontalLineLabel(show: true,
                            alignment: Alignment.topRight,
                            labelResolver: (_) => 'Goal ',
                            style: GoogleFonts.poppins(fontSize: 10, color: _green, fontWeight: FontWeight.bold))),
                  ]),
                ),
              ),
            ),

            // ── B. Sleep Goal Comparison (Dual Line) ─────────────────────
            _ChartCard(
              title: 'B. Sleep vs Target',
              subtitle: 'Actual hours vs 8h goal',
              height: 220,
              cardColor: cardC,
              textP: textP,
              textS: textS,
              child: LineChart(
                LineChartData(
                  minY: analytics.sleepHours.fold(analytics.sleepTarget, (m, v) => v < m ? v : m) - 1, 
                  maxY: analytics.sleepHours.fold(analytics.sleepTarget, (m, v) => v > m ? v : m) + 2,
                  lineBarsData: [
                    LineChartBarData(
                      spots: List.generate(n, (i) => FlSpot(i.toDouble(), analytics.sleepHours[i])),
                      isCurved: true, color: _green, barWidth: 3,
                      dotData: FlDotData(show: true,
                          getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                              radius: 4, color: _green, strokeColor: Colors.white, strokeWidth: 2)),
                      belowBarData: BarAreaData(show: true, color: _green.withOpacity(0.12)),
                    ),
                    LineChartBarData(
                      spots: List.generate(n, (i) => FlSpot(i.toDouble(), analytics.sleepTarget)),
                      isCurved: false, color: Colors.green.shade400, barWidth: 2,
                      dashArray: [6, 4],
                      dotData: const FlDotData(show: false),
                    ),
                  ],
                  titlesData: _defaultTitles(labels),
                  gridData: _defaultGridData(),
                  borderData: FlBorderData(show: false),
                ),
              ),
              legend: [
                _LegendItem(color: _green, label: 'Actual', textS: textS),
                _LegendItem(color: const Color(0xFF4ADE80), label: 'Target (8h)', dashed: true, textS: textS),
              ],
            ),

            // ── C. Bed & Wake Time Pattern ────────────────────────────────
            _ChartCard(
              title: 'C. Sleep Consistency',
              subtitle: 'Bed-time & wake-time per day',
              height: 220,
              cardColor: cardC,
              textP: textP,
              textS: textS,
              child: LineChart(
                LineChartData(
                  minY: analytics.bedHour.fold(analytics.wakeHour.first, (m, v) => v < m ? v : m) - 1, 
                  maxY: analytics.wakeHour.fold(analytics.bedHour.first, (m, v) => v > m ? v : m) + 1,
                  lineBarsData: [
                    LineChartBarData(
                      spots: List.generate(n, (i) => FlSpot(i.toDouble(), analytics.bedHour[i])),
                      isCurved: true, color: Colors.indigo.shade400, barWidth: 3,
                      dotData: FlDotData(show: true,
                          getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                              radius: 4, color: Colors.indigo.shade400, strokeColor: Colors.white, strokeWidth: 2)),
                    ),
                    LineChartBarData(
                      spots: List.generate(n, (i) => FlSpot(i.toDouble(), analytics.wakeHour[i])),
                      isCurved: true, color: const Color(0xFFFACC15), barWidth: 3,
                      dotData: FlDotData(show: true,
                          getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                              radius: 4, color: const Color(0xFFFACC15), strokeColor: Colors.white, strokeWidth: 2)),
                    ),
                  ],
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true, reservedSize: 28,
                        getTitlesWidget: (v, _) => Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(v.toInt() < labels.length ? labels[v.toInt()] : '',
                              style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade600)),
                        ),
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true, reservedSize: 38,
                        getTitlesWidget: (v, _) {
                          final h = v.toInt() % 24;
                          final suffix = h < 12 ? 'am' : 'pm';
                          final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
                          return Text('$h12$suffix',
                              style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey.shade500));
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: _defaultGridData(),
                  borderData: FlBorderData(show: false),
                ),
              ),
              legend: [
                _LegendItem(color: Colors.indigo.shade400, label: 'Bed time', textS: textS),
                _LegendItem(color: const Color(0xFFFACC15), label: 'Wake time', textS: textS),
              ],
            ),

            // ── D. Cumulative Sleep Deficit ───────────────────────────────
            _ChartCard(
              title: 'D. Cumulative Sleep Deficit',
              subtitle: 'Running total vs 8h/night standard',
              height: 220,
              cardColor: cardC,
              textP: textP,
              textS: textS,
              child: LineChart(
                LineChartData(
                  minY: analytics.cumulativeSleepDeficit.fold(0.0, (m, v) => v < m ? v : m) - 1,
                  maxY: analytics.cumulativeSleepDeficit.fold(0.0, (m, v) => v > m ? v : m) + 1,
                  lineBarsData: [
                    LineChartBarData(
                      spots: List.generate(n, (i) => FlSpot(
                        i.toDouble(),
                        i < analytics.cumulativeSleepDeficit.length
                            ? analytics.cumulativeSleepDeficit[i]
                            : 0,
                      )),
                      isCurved: true, color: Colors.red.shade400, barWidth: 3,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.red.shade300.withOpacity(0.18),
                        cutOffY: 0, applyCutOffY: true,
                      ),
                      aboveBarData: BarAreaData(
                        show: true,
                        color: Colors.green.shade300.withOpacity(0.18),
                        cutOffY: 0, applyCutOffY: true,
                      ),
                    ),
                  ],
                  extraLinesData: ExtraLinesData(horizontalLines: [
                    HorizontalLine(y: 0, color: Colors.grey.shade400, strokeWidth: 1.5, dashArray: [6, 3]),
                  ]),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true, reservedSize: 28,
                        getTitlesWidget: (v, _) => Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(v.toInt() < labels.length ? labels[v.toInt()] : '',
                              style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade600)),
                        ),
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true, reservedSize: 36,
                        getTitlesWidget: (v, _) => Text('${v.toStringAsFixed(0)}h',
                            style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey.shade500)),
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: _defaultGridData(),
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),

            // ── Insight ───────────────────────────────────────────────────
            _InsightCard(
              icon: Icons.bedtime_rounded,
              color: _green,
              title: 'Sleep Insight',
              text:
                  'You averaged ${analytics.sleepAvgHours.toStringAsFixed(1)}h of sleep this week '
                  '- target is ${analytics.sleepTarget.toStringAsFixed(0)}h.  '
                  'Goal met on ${analytics.sleepGoalDays} out of $n days.  '
                  '${analytics.sleepTrendUp ? 'Sleep is improving - keep it up!' : 'Try maintaining a consistent bed-time to boost your score.'}',
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  FlTitlesData _defaultTitles(List<String> labels) => FlTitlesData(
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true, reservedSize: 28,
            getTitlesWidget: (v, _) {
              final idx = v.toInt();
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(idx < labels.length ? labels[idx] : '',
                    style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade600)),
              );
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true, reservedSize: 38,
            getTitlesWidget: (v, _) => Text(v.toStringAsFixed(0),
                style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey.shade500)),
          ),
        ),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      );

  FlGridData _defaultGridData() => FlGridData(
        show: true, drawVerticalLine: false,
        getDrawingHorizontalLine: (_) =>
            FlLine(color: Colors.grey.shade200, strokeWidth: 1),
      );
}

// ──────────────────────────────────────────────────────────────────────────────
// Shared widgets
// ──────────────────────────────────────────────────────────────────────────────

class _SumItem {
  const _SumItem(this.label, this.value, this.color);
  final String label, value;
  final Color color;
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.items, required this.cardColor, required this.textP, required this.textS});
  final List<_SumItem> items;
  final Color cardColor, textP, textS;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12)],
      ),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: items.map((e) => Expanded(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(e.value,
                style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: e.color)),
            const SizedBox(height: 2),
            Text(e.label,
                style: GoogleFonts.poppins(fontSize: 11, color: textS)),
          ]),
        )).toList(),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.height,
    required this.child,
    required this.cardColor,
    required this.textP,
    required this.textS,
    this.legend = const [],
  });

  final String title, subtitle;
  final double height;
  final Widget child;
  final List<_LegendItem> legend;
  final Color cardColor, textP, textS;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 14, offset: const Offset(0, 4))],
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 12, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700, color: textP)),
          const SizedBox(height: 2),
          Text(subtitle, style: GoogleFonts.poppins(fontSize: 12, color: textS)),
          if (legend.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 14, children: legend),
          ],
          const SizedBox(height: 14),
          SizedBox(height: height, child: child),
        ]),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label, required this.textS, this.dashed = false});
  final Color color;
  final String label;
  final bool dashed;
  final Color textS;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 20, height: 3, color: color),
      const SizedBox(width: 4),
      Text(label, style: GoogleFonts.poppins(fontSize: 11, color: textS)),
    ]);
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.text,
  });
  final IconData icon;
  final Color color;
  final String title, text;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
            const SizedBox(height: 4),
            Text(text, style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF475569), height: 1.5)),
          ]),
        ),
      ]),
    );
  }
}
