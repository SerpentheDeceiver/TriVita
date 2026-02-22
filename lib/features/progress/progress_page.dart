import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/analytics_provider.dart';
import 'analytics_data.dart';
import 'sleep_analysis_page.dart';
import 'hydration_analysis_page.dart';
import 'nutrition_analysis_page.dart';

class ProgressPage extends ConsumerWidget {
  const ProgressPage({super.key});

  static List<String> _weekLabels() {
    final now     = DateTime.now();
    final month   = _monthAbbr(now.month);
    final lastDay = DateTime(now.year, now.month + 1, 0).day;
    return [
      'Week 1  ($month 1-7)',
      'Week 2  ($month 8-14)',
      'Week 3  ($month 15-21)',
      'Week 4  ($month 22-$lastDay)',
    ];
  }

  static String _monthAbbr(int m) => const [
        '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ][m];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analyticsState = ref.watch(analyticsProvider);
    final analytics      = analyticsState.current;
    final loading        = analyticsState.loading;
    final error          = analyticsState.error;
    final selectedWeek   = analyticsState.selectedWeek;
    final weekLabels     = _weekLabels();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // â”€â”€ Header â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              Text('Progress',
                  style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFFE8F5E9) : const Color(0xFF1B3A1E))),
              const SizedBox(height: 4),
              Text(analytics?.dateRange ?? '7-day summary',
                  style: GoogleFonts.poppins(
                      fontSize: 13, color: Colors.grey.shade500)),
              const SizedBox(height: 16),

              // â”€â”€ Week Dropdown â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Theme.of(context).brightness == Brightness.dark 
                      ? const Color(0xFF384939) 
                      : const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: selectedWeek,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded,
                        color: Color(0xFF0EA5A4)),
                    style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).brightness == Brightness.dark 
                            ? const Color(0xFFE8F5E9) 
                            : const Color(0xFF1E293B)),
                    items: List.generate(
                      4,
                      (i) => DropdownMenuItem(
                          value: i + 1, child: Text(weekLabels[i])),
                    ),
                    onChanged: (w) {
                      if (w != null) {
                        ref.read(analyticsProvider.notifier).selectWeek(w);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // â”€â”€ Loading â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              if (loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: CircularProgressIndicator(color: Color(0xFF2E7D32)),
                  ),
                )

              // â”€â”€ Error / No Data â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              else if (error != null || analytics == null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF2E7D32), Color(0xFF43A047)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF2E7D32).withOpacity(0.25),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              )
                            ],
                          ),
                          child: const Icon(Icons.bar_chart_rounded,
                              size: 48, color: Colors.white),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Your journey starts here!',
                          style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).brightness == Brightness.dark 
                                  ? const Color(0xFFE8F5E9) 
                                  : const Color(0xFF1E293B)),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Log your sleep, water, and nutrition\nto see your weekly progress charts.',
                          style: GoogleFonts.poppins(
                              fontSize: 13, color: Colors.grey.shade500),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        OutlinedButton.icon(
                          onPressed: () =>
                              ref.read(analyticsProvider.notifier).refresh(),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text('Refresh',
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600, fontSize: 14)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF2E7D32),
                            side: const BorderSide(color: Color(0xFF2E7D32), width: 1.5),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                )

              // â”€â”€ Data â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              else ...[
                // Wellness banner
                _WellnessBanner(a: analytics),
                const SizedBox(height: 28),

                Text('Health Metrics',
                    style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).brightness == Brightness.dark 
                            ? const Color(0xFFE8F5E9) 
                            : const Color(0xFF1E293B))),
                const SizedBox(height: 4),
                Text('Tap a card to explore detailed analysis',
                    style: GoogleFonts.poppins(
                        fontSize: 13, color: Colors.grey.shade500)),
                const SizedBox(height: 16),

                _MetricCard(
                  title: 'Sleep',
                  icon: Icons.bedtime_rounded,
                  accentColor: const Color(0xFF8B5CF6),
                  avgLabel:
                      '${analytics.sleepAvgHours.toStringAsFixed(1)}h avg',
                  goalLabel:
                      '${analytics.sleepGoalDays}/${analytics.count} days goal',
                  trendUp: analytics.sleepTrendUp,
                  sparkSpots: List.generate(analytics.sleepHours.length,
                      (i) => FlSpot(i.toDouble(), analytics.sleepHours[i])),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) => const SleepAnalysisPage())),
                ),
                const SizedBox(height: 14),

                _MetricCard(
                  title: 'Hydration',
                  icon: Icons.water_drop_rounded,
                  accentColor: const Color(0xFF3B82F6),
                  avgLabel: '${analytics.hydrationAvgMl.round()} ml avg',
                  goalLabel:
                      '${analytics.hydrationGoalDays}/${analytics.count} days goal',
                  trendUp: analytics.hydrationTrendUp,
                  sparkSpots: List.generate(analytics.hydrationMl.length,
                      (i) => FlSpot(
                          i.toDouble(), analytics.hydrationMl[i] / 100)),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) => const HydrationAnalysisPage())),
                ),
                const SizedBox(height: 14),

                _MetricCard(
                  title: 'Nutrition',
                  icon: Icons.restaurant_rounded,
                  accentColor: const Color(0xFF10B981),
                  avgLabel: '${analytics.avgCalories.round()} kcal avg',
                  goalLabel:
                      '${analytics.nutritionAvgScore.toStringAsFixed(0)} avg score',
                  trendUp: analytics.nutritionTrendUp,
                  sparkSpots: List.generate(analytics.calories.length,
                      (i) => FlSpot(
                          i.toDouble(), analytics.calories[i] / 100)),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) => const NutritionAnalysisPage())),
                ),
                const SizedBox(height: 24),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// â”€â”€ Wellness Banner â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _WellnessBanner extends StatelessWidget {
  const _WellnessBanner({required this.a});
  final AnalyticsData a;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2E7D32), Color(0xFF43A047)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2E7D32).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Wellness Overview',
              style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withOpacity(0.9))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(a.weekLabel,
                style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
          ),
        ]),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _stat('${a.wellnessAvg.toStringAsFixed(0)}', 'Avg Wellness'),
            _stat('${a.sleepGoalDays}/${a.count}', 'Sleep Goals'),
            _stat('${a.hydrationGoalDays}/${a.count}', 'Hydra Goals'),
          ],
        ),
      ]),
    );
  }

  Widget _stat(String value, String label) => Column(children: [
        Text(value,
            style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white)),
        const SizedBox(height: 2),
        Text(label,
            style: GoogleFonts.poppins(
                fontSize: 11, color: Colors.white.withOpacity(0.8))),
      ]);
}

// â”€â”€ Metric Card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.avgLabel,
    required this.goalLabel,
    required this.trendUp,
    required this.sparkSpots,
    required this.onTap,
  });

  final String title, avgLabel, goalLabel;
  final IconData icon;
  final Color accentColor;
  final bool trendUp;
  final List<FlSpot> sparkSpots;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 16,
                offset: const Offset(0, 6)),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: accentColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).brightness == Brightness.dark 
                                ? const Color(0xFFE8F5E9) 
                                : const Color(0xFF1E293B))),
                    Text(avgLabel,
                        style: GoogleFonts.poppins(
                            fontSize: 12, color: Colors.grey.shade500)),
                  ]),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: (trendUp ? Colors.green : Colors.red).withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                trendUp ? '+ Up' : '- Down',
                style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: trendUp
                        ? Colors.green.shade700
                        : Colors.red.shade600),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          if (sparkSpots.isNotEmpty)
            SizedBox(
              height: 60,
              child: LineChart(LineChartData(
                lineBarsData: [
                  LineChartBarData(
                    spots: sparkSpots,
                    isCurved: true,
                    color: accentColor,
                    barWidth: 2.5,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                        show: true,
                        color: accentColor.withOpacity(0.10)),
                  ),
                ],
                titlesData: const FlTitlesData(
                  bottomTitles:
                      AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles:
                      AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles:
                      AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles:
                      AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
              )),
            ),
          const SizedBox(height: 12),
          Row(children: [
            Text(goalLabel,
                style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: accentColor)),
            const Spacer(),
            Text('View Analysis',
                style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: accentColor)),
            const SizedBox(width: 4),
            Icon(Icons.arrow_forward_ios_rounded,
                size: 12, color: accentColor),
          ]),
        ]),
      ),
    );
  }
}
