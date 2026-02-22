import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/analytics_provider.dart';

class NutritionAnalysisPage extends ConsumerWidget {
  const NutritionAnalysisPage({super.key});

  static const _green = Color(0xFF2E7D32);
  static const _surface = Colors.white;
  static const _bg = Color(0xFFF8FAFC);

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
    final target   = analytics.calorieTarget;
    final avgCals  = analytics.avgCalories.round();
    final goalDays = analytics.calories.where((v) => v <= target * 1.1 && v >= target * 0.8).length;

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
        title: Text('Nutrition Analysis',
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
                _SumItem('Avg Calories', '${avgCals}kcal', _green),
                _SumItem('Avg Score', '${analytics.nutritionAvgScore.toStringAsFixed(0)}%', _green),
                _SumItem('On-Target', '$goalDays/$n days', goalDays >= (n * 0.7).ceil() ? Colors.green : Colors.orange),
                _SumItem('Trend', analytics.nutritionTrendUp ? '+ Up' : '- Down',
                    analytics.nutritionTrendUp ? Colors.green : Colors.red),
              ],
            ),
            const SizedBox(height: 20),

            // ── A. Daily Calorie Intake (Bar) ────────────────────────────
            _ChartCard(
              title: 'A. Daily Calorie Intake',
              subtitle: 'Calories consumed per day  |  Target: ${target.round()} kcal',
              height: 230,
              cardColor: cardC,
              textP: textP,
              textS: textS,
              child: BarChart(
                BarChartData(
                  minY: 0,
                  maxY: analytics.calories.fold(target.toDouble() * 1.2, (m, v) => v > m ? v.toDouble() : m) + 500,
                  barGroups: List.generate(n, (i) {
                    final cal = analytics.calories[i].toDouble();
                    return BarChartGroupData(x: i, barRods: [
                      BarChartRodData(
                        toY: cal,
                        width: 20,
                        borderRadius: BorderRadius.circular(6),
                        gradient: LinearGradient(
                          colors: cal <= target * 1.1
                              ? [const Color(0xFF4ADE80), _green]
                              : [Colors.orange.shade300, Colors.orange.shade600],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                      ),
                    ]);
                  }),
                  extraLinesData: ExtraLinesData(horizontalLines: [
                    HorizontalLine(
                        y: target,
                        color: Colors.orange.shade400.withOpacity(0.8),
                        strokeWidth: 1.5,
                        dashArray: [6, 3],
                        label: HorizontalLineLabel(
                            show: true,
                            labelResolver: (_) => ' ${target.round()}kcal',
                            style: GoogleFonts.poppins(fontSize: 10, color: Colors.orange.shade700))),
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
                        interval: 750,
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

            // ── B. Calorie Trend (Line) ──────────────────────────────────
            _ChartCard(
              title: 'B. Calorie Trend',
              subtitle: 'Actual vs ${target.round()} kcal goal this week',
              height: 220,
              cardColor: cardC,
              textP: textP,
              textS: textS,
              child: LineChart(
                LineChartData(
                  minY: analytics.calories.fold(target.toDouble(), (m, v) => v < m ? v.toDouble() : m) - 300, 
                  maxY: analytics.calories.fold(target.toDouble(), (m, v) => v > m ? v.toDouble() : m) + 300,
                  lineBarsData: [
                    LineChartBarData(
                      spots: List.generate(n, (i) => FlSpot(i.toDouble(), analytics.calories[i].toDouble())),
                      isCurved: true, color: _green, barWidth: 3,
                      dotData: FlDotData(show: true,
                          getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                              radius: 4, color: _green, strokeColor: Colors.white, strokeWidth: 2)),
                      belowBarData: BarAreaData(show: true, color: _green.withOpacity(0.10)),
                    ),
                    LineChartBarData(
                      spots: List.generate(n, (i) => FlSpot(i.toDouble(), target)),
                      isCurved: false, color: Colors.orange.shade400, barWidth: 2,
                      dashArray: [6, 4],
                      dotData: const FlDotData(show: false),
                    ),
                  ],
                  titlesData: _defaultTitles(labels, interval: 300),
                  gridData: _defaultGridData(),
                  borderData: FlBorderData(show: false),
                ),
              ),
              legend: [
                _LegendItem(color: _green, label: 'Actual', textS: textS),
                _LegendItem(color: const Color(0xFFFB923C), label: 'Target', dashed: true, textS: textS),
              ],
            ),

            // ── C. Macro Breakdown (Pie) ─────────────────────────────────
            _ChartCard(
              title: 'C. Weekly Macro Breakdown',
              subtitle: 'Average protein  |  carbs  |  fat distribution',
              height: 230,
              cardColor: cardC,
              textP: textP,
              textS: textS,
              child: Row(children: [
                Expanded(
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 3,
                      centerSpaceRadius: 36,
                      sections: [
                        PieChartSectionData(
                          value: analytics.avgProtein,
                          color: _green,
                          title: '${analytics.avgProtein.round()}g',
                          radius: 65,
                          titleStyle: GoogleFonts.poppins(
                              fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        PieChartSectionData(
                          value: analytics.avgCarbs,
                          color: const Color(0xFF6366F1),
                          title: '${analytics.avgCarbs.round()}g',
                          radius: 65,
                          titleStyle: GoogleFonts.poppins(
                              fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        PieChartSectionData(
                          value: analytics.avgFat,
                          color: const Color(0xFFF59E0B),
                          title: '${analytics.avgFat.round()}g',
                          radius: 65,
                          titleStyle: GoogleFonts.poppins(
                              fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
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
                    _PieLegend(color: _green, label: 'Protein', value: '${analytics.avgProtein.round()}g avg', textP: textP, textS: textS),
                    const SizedBox(height: 10),
                    _PieLegend(color: const Color(0xFF6366F1), label: 'Carbs', value: '${analytics.avgCarbs.round()}g avg', textP: textP, textS: textS),
                    const SizedBox(height: 10),
                    _PieLegend(color: const Color(0xFFF59E0B), label: 'Fat', value: '${analytics.avgFat.round()}g avg', textP: textP, textS: textS),
                  ],
                ),
              ]),
            ),

            // ── D. Meal Timing Calories (Bar) ────────────────────────────
            _ChartCard(
              title: 'D. Meal Timing Breakdown',
              subtitle: 'Average calories per meal type across 7 days',
              height: 230,
              cardColor: cardC,
              textP: textP,
              textS: textS,
              child: BarChart(
                BarChartData(
                  minY: 0,
                  maxY: [analytics.mealBreakfastAvg, analytics.mealLunchAvg, analytics.mealAfternoonBreakAvg, analytics.mealDinnerAvg].fold(600.0, (m, v) => v > m ? v : m) + 150,
                  barGroups: [
                    _mealBar(0, analytics.mealBreakfastAvg, const Color(0xFFFBBF24)),
                    _mealBar(1, analytics.mealLunchAvg, _green),
                    _mealBar(2, analytics.mealAfternoonBreakAvg, const Color(0xFFA78BFA)),
                    _mealBar(3, analytics.mealDinnerAvg, const Color(0xFFF87171)),
                  ],
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true, reservedSize: 28,
                        getTitlesWidget: (v, _) {
                          const labels = ['Breakfast', 'Lunch', 'Snack', 'Dinner'];
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(labels[v.toInt()],
                                style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey.shade600)),
                          );
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true, reservedSize: 38,
                        interval: 200,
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

            // ── E. Weekly Nutrition Score Gauge ──────────────────────────
            _ChartCard(
              title: 'E. Weekly Nutrition Score',
              subtitle: 'Composite score based on calorie balance & consistency',
              height: 200,
              cardColor: cardC,
              textP: textP,
              textS: textS,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${analytics.nutritionAvgScore.toStringAsFixed(0)}',
                    style: GoogleFonts.poppins(
                        fontSize: 56, fontWeight: FontWeight.bold, color: _green),
                  ),
                  Text('/100', style: GoogleFonts.poppins(fontSize: 18, color: Colors.grey.shade500)),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: analytics.nutritionAvgScore / 100,
                      minHeight: 12,
                      backgroundColor: Colors.grey.shade200,
                      color: _green,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _scoreLabel(analytics.nutritionAvgScore),
                    style: GoogleFonts.poppins(
                        fontSize: 13, fontWeight: FontWeight.w600, color: _green),
                  ),
                ],
              ),
            ),

            // ── Insight ───────────────────────────────────────────────────
            _InsightCard(
              icon: Icons.restaurant_rounded,
              color: _green,
              title: 'Nutrition Insight',
              text:
                  'Your average intake is ${avgCals}kcal vs a ${target.round()}kcal target.  '
                  'Goal met on $goalDays out of $n days.  '
                  '${(goalDays/n) > 0.8 ? 'Excellent nutritional consistency!' : (goalDays/n) > 0.5 ? 'Good progress, try to stay closer to your calorie goal.' : 'Focus on meal planning to meet your daily targets consistently.'}',
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  BarChartGroupData _mealBar(int x, double value, Color color) =>
      BarChartGroupData(x: x, barRods: [
        BarChartRodData(
            toY: value,
            width: 40,
            color: color,
            borderRadius: BorderRadius.circular(6)),
      ]);

  String _scoreLabel(double score) {
    if (score >= 85) return 'Excellent';
    if (score >= 70) return 'Good';
    if (score >= 55) return 'Fair';
    return 'Needs Work';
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
                style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: e.color)),
            const SizedBox(height: 2),
            Text(e.label, style: GoogleFonts.poppins(fontSize: 10, color: textS)),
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
