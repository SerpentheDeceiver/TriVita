import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/analytics_provider.dart';

class HydrationAnalysisPage extends ConsumerWidget {
  const HydrationAnalysisPage({super.key});

  static const _green = Color(0xFF2E7D32);
  static const _surface = Colors.white;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analytics = ref.watch(analyticsProvider).current;
    if (analytics == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: const Center(child: CircularProgressIndicator(color: _green)),
      );
    }
    final n        = analytics.count;
    final labels   = analytics.dayLabels;
    final goalDays = analytics.hydrationGoalDays;
    final avgMl    = analytics.hydrationAvgMl.round();
    final target   = analytics.hydrationTarget;
    final maxY     = (target * 1.4).ceilToDouble();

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
        title: Text('Hydration Analysis',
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
                _SumItem('Avg Intake', '${avgMl}ml', _green),
                _SumItem('Avg Score', '${analytics.hydrationAvgScore.toStringAsFixed(0)}%', _green),
                _SumItem('Goal Days', '$goalDays/$n', goalDays >= (n * 0.5).ceil() ? Colors.green : Colors.orange),
                _SumItem('Trend', analytics.hydrationTrendUp ? '+ Up' : '- Down',
                    analytics.hydrationTrendUp ? Colors.green : Colors.red),
              ],
            ),
            const SizedBox(height: 20),

            // ── A. Daily Intake Bar ──────────────────────────────────────
            _ChartCard(
              title: 'A. Daily Hydration Intake',
              subtitle: 'Water consumed per day  |  Target: 2500 ml',
              height: 230,
              cardColor: cardC,
              textP: textP,
              textS: textS,
              child: BarChart(
                BarChartData(
                  minY: 0,
                  maxY: maxY,
                  barGroups: List.generate(n, (i) {
                    final ml = analytics.hydrationMl[i].toDouble();
                    final met = ml >= target;
                    return BarChartGroupData(x: i, barRods: [
                      BarChartRodData(
                        toY: ml,
                        width: 20,
                        borderRadius: BorderRadius.circular(6),
                        color: met ? _green : _green.withOpacity(0.40),
                      ),
                    ]);
                  }),
                  extraLinesData: ExtraLinesData(horizontalLines: [
                    HorizontalLine(
                        y: target,
                        color: Colors.green.shade400.withOpacity(0.7),
                        strokeWidth: 1.5,
                        dashArray: [6, 3],
                        label: HorizontalLineLabel(
                            show: true,
                            labelResolver: (_) => ' ${target.round()}ml',
                            style: GoogleFonts.poppins(fontSize: 10, color: Colors.green.shade600))),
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
                        showTitles: true, reservedSize: 44,
                        interval: 800,
                        getTitlesWidget: (v, _) => Text('${v.toInt()}',
                            style: GoogleFonts.poppins(fontSize: 9, color: Colors.grey.shade500)),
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
                ),
              ),
            ),

            // ── B. Actual vs Target Line ─────────────────────────────────
            _ChartCard(
              title: 'B. Hydration vs Daily Goal',
              subtitle: 'Actual intake vs 2500 ml target',
              height: 220,
              cardColor: cardC,
              textP: textP,
              textS: textS,
              child: LineChart(
                LineChartData(
                  minY: analytics.hydrationMl.fold(target.toDouble(), (m, v) => v < m ? v.toDouble() : m) - 500, 
                  maxY: analytics.hydrationMl.fold(target.toDouble(), (m, v) => v > m ? v.toDouble() : m) + 500,
                  lineBarsData: [
                    LineChartBarData(
                      spots: List.generate(n, (i) => FlSpot(i.toDouble(), analytics.hydrationMl[i].toDouble())),
                      isCurved: true, color: _green, barWidth: 3,
                      dotData: FlDotData(show: true,
                          getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                              radius: 4, color: _green, strokeColor: Colors.white, strokeWidth: 2)),
                      belowBarData: BarAreaData(show: true, color: _green.withOpacity(0.10)),
                    ),
                    LineChartBarData(
                      spots: List.generate(n, (i) => FlSpot(i.toDouble(), target)),
                      isCurved: false, color: Colors.green.shade400, barWidth: 2,
                      dashArray: [6, 4],
                      dotData: const FlDotData(show: false),
                    ),
                  ],
                  titlesData: _defaultTitles(labels, interval: 500),
                  gridData: _defaultGridData(),
                  borderData: FlBorderData(show: false),
                ),
              ),
              legend: [
                _LegendItem(color: _green, label: 'Actual', textS: textS),
                _LegendItem(color: const Color(0xFF4ADE80), label: 'Target (2500ml)', dashed: true, textS: textS),
              ],
            ),

            // ── C. Time-of-Day Hydration (Bar) ───────────────────────────
            _ChartCard(
              title: 'C. Hydration by Time of Day',
              subtitle: 'Avg ml per time block across period',
              height: 230,
              cardColor: cardC,
              textP: textP,
              textS: textS,
              child: BarChart(
                BarChartData(
                  minY: 0,
                  maxY: analytics.hydrationTimeBlocks.fold(400.0, (m, v) => v > m ? v : m) + 100,
                  barGroups: List.generate(analytics.hydrationTimeBlocks.length, (i) {
                    return BarChartGroupData(x: i, barRods: [
                      BarChartRodData(
                        toY: analytics.hydrationTimeBlocks[i],
                        width: 22,
                        borderRadius: BorderRadius.circular(6),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF4ADE80), _green],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                      ),
                    ]);
                  }),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true, reservedSize: 32,
                        getTitlesWidget: (v, _) {
                          final timeLabels = analytics.hydrationTimeLabels;
                          final idx = v.toInt();
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(idx < timeLabels.length ? timeLabels[idx] : '',
                                style: GoogleFonts.poppins(fontSize: 9, color: Colors.grey.shade600)),
                          );
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true, reservedSize: 36,
                        interval: 150,
                        getTitlesWidget: (v, _) => Text('${v.toInt()}ml',
                            style: GoogleFonts.poppins(fontSize: 9, color: Colors.grey.shade500)),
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
                ),
              ),
            ),

            // ── D. Goal Met vs Missed (Pie) ──────────────────────────────
            _ChartCard(
              title: 'D. Goal Achievement',
              subtitle: 'Days goal met vs missed this week',
              height: 220,
              cardColor: cardC,
              textP: textP,
              textS: textS,
              child: Row(children: [
                Expanded(
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 3,
                      centerSpaceRadius: 40,
                      sections: [
                        PieChartSectionData(
                          value: goalDays.toDouble(),
                          color: _green,
                          title: '$goalDays',
                          radius: 60,
                          titleStyle: GoogleFonts.poppins(
                              fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        PieChartSectionData(
                          value: (n - goalDays).toDouble(),
                          color: Colors.grey.shade200,
                          title: '${n - goalDays}',
                          radius: 55,
                          titleStyle: GoogleFonts.poppins(
                              fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                   children: [
                    _PieLegend(color: _green, label: 'Goal Met', value: '$goalDays days', textP: textP, textS: textS),
                    const SizedBox(height: 12),
                    _PieLegend(color: isD ? Colors.grey.shade700 : Colors.grey.shade300, label: 'Below Goal', value: '${n - goalDays} days', textP: textP, textS: textS),
                    const SizedBox(height: 16),
                    Text('${(n > 0 ? (goalDays / n) * 100 : 0).toStringAsFixed(0)}%',
                        style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: _green)),
                    Text('success rate',
                        style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade500)),
                  ],
                ),
              ]),
            ),

            // ── Insight ───────────────────────────────────────────────────
            _InsightCard(
              icon: Icons.water_drop_rounded,
              color: _green,
              title: 'Hydration Insight',
              text:
                  'You met your ${target.round()}ml daily goal on $goalDays out of $n days '
                  '(${(n > 0 ? (goalDays / n) * 100 : 0).toStringAsFixed(0)}% success rate).  '
                  '${(goalDays / n) > 0.8 ? 'Excellent hydration habits!' : (goalDays / n) > 0.5 ? 'Good effort, but try to be more consistent.' : 'Focus on increasing your water intake to reach your health goals.'}',
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  FlTitlesData _defaultTitles(List<String> labels, {double interval = 1}) =>
      FlTitlesData(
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
            showTitles: true, reservedSize: 44,
            interval: interval,
            getTitlesWidget: (v, _) => Text(v.toInt().toString(),
                style: GoogleFonts.poppins(fontSize: 9, color: Colors.grey.shade500)),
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
// Shared widgets  (duplicated from sleep page for file independence)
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
            Text(e.label, style: GoogleFonts.poppins(fontSize: 11, color: textS)),
          ]),
        )).toList(),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title, required this.subtitle,
    required this.height, required this.child, 
    required this.cardColor, required this.textP, required this.textS,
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
          if (legend.isNotEmpty) ...[const SizedBox(height: 8), Wrap(spacing: 14, children: legend)],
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
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 20, height: 3, color: color),
        const SizedBox(width: 4),
        Text(label, style: GoogleFonts.poppins(fontSize: 11, color: textS)),
      ]);
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.icon, required this.color, required this.title, required this.text});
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
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
          const SizedBox(height: 4),
          Text(text, style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF475569), height: 1.5)),
        ])),
      ]),
    );
  }
}

class _PieLegend extends StatelessWidget {
  const _PieLegend({required this.color, required this.label, required this.value, required this.textP, required this.textS});
  final Color color;
  final String label, value;
  final Color textP, textS;
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 8),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: textP)),
        Text(value, style: GoogleFonts.poppins(fontSize: 11, color: textS)),
      ]),
    ]);
  }
}
