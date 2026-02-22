import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../sleep/sleep_page.dart';
import '../hydration/hydration_page.dart';
import '../nutrition/nutrition_page.dart';

class AddPage extends StatelessWidget {
  const AddPage({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul',
        'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final dateString =
        '${weekdays[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          // ── Gradient Header ──────────────────────────────────────
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2E7D32), Color(0xFF43A047)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Date chip
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.calendar_today_rounded,
                            size: 13, color: Colors.white),
                        const SizedBox(width: 6),
                        Text(dateString,
                            style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: Colors.white,
                                fontWeight: FontWeight.w500)),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    Text('Quick Log',
                        style: GoogleFonts.poppins(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            height: 1.1)),
                    const SizedBox(height: 6),
                    Text('Track your health in seconds',
                        style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: Colors.white.withValues(alpha: 0.78))),
                    const SizedBox(height: 20),
                    // Stats strip
                    Row(children: [
                      _HeaderStat(label: 'Meals', icon: Icons.restaurant_rounded),
                      const SizedBox(width: 12),
                      _HeaderStat(label: 'Water', icon: Icons.water_drop_rounded),
                      const SizedBox(width: 12),
                      _HeaderStat(label: 'Sleep', icon: Icons.bedtime_rounded),
                    ]),
                  ],
                ),
              ),
            ),
          ),

          // ── Cards ────────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Choose what to log',
                      style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Theme.of(context).brightness == Brightness.dark 
                              ? const Color(0xFF8EAD91) 
                              : const Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.2)),
                  const SizedBox(height: 14),

                  _LogCard(
                    icon: Icons.restaurant_rounded,
                    title: 'Log Meal',
                    description: 'Track breakfast, lunch, dinner & snacks',
                    gradient: const [Color(0xFF2E7D32), Color(0xFF43A047)],
                    bgColor: Theme.of(context).brightness == Brightness.dark 
                        ? const Color(0xFF1B3A1E) 
                        : const Color(0xFFE8F5E9),
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(
                            builder: (_) => const NutritionPage())),
                  ),
                  const SizedBox(height: 14),

                  _LogCard(
                    icon: Icons.water_drop_rounded,
                    title: 'Log Water',
                    description: 'Stay on top of your daily hydration goal',
                    gradient: const [Color(0xFF43A047), Color(0xFF66BB6A)],
                    bgColor: Theme.of(context).brightness == Brightness.dark 
                        ? const Color(0xFF2E3D2F) 
                        : const Color(0xFFF1F8F1),
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(
                            builder: (_) => const HydrationPage())),
                  ),
                  const SizedBox(height: 14),

                  _LogCard(
                    icon: Icons.bedtime_rounded,
                    title: 'Log Sleep',
                    description: 'Record your sleep hours & quality score',
                    gradient: const [Color(0xFF66BB6A), Color(0xFF81C784)],
                    bgColor: Theme.of(context).brightness == Brightness.dark 
                        ? const Color(0xFF384939) 
                        : const Color(0xFFF8FFF8),
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(
                            builder: (_) => const SleepPage())),
                  ),
                  const SizedBox(height: 28),

                  // ── Tip banner ───────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF2E7D32).withValues(alpha: 0.09),
                          const Color(0xFF43A047).withValues(alpha: 0.09),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color:
                              const Color(0xFF2E7D32).withValues(alpha: 0.22)),
                    ),
                    child: Row(children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E7D32).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.lightbulb_rounded,
                            color: Color(0xFF2E7D32), size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Daily tip',
                                  style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF2E7D32))),
                              const SizedBox(height: 3),
                              Text(
                                'Consistent logging helps the AI give you smarter, personalised insights.',
                                style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: Theme.of(context).brightness == Brightness.dark 
                                        ? const Color(0xFF94A3B8) 
                                        : const Color(0xFF475569),
                                    height: 1.45),
                              ),
                            ]),
                      ),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Header stat chip
// ─────────────────────────────────────────────────────────────────────────────

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: Colors.white),
        const SizedBox(width: 5),
        Text(label,
            style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.white,
                fontWeight: FontWeight.w500)),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Log card
// ─────────────────────────────────────────────────────────────────────────────

class _LogCard extends StatelessWidget {
  const _LogCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.gradient,
    required this.bgColor,
    required this.onTap,
  });

  final IconData icon;
  final String title, description;
  final List<Color> gradient;
  final Color bgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: gradient[1].withValues(alpha: 0.14),
                blurRadius: 22,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(children: [
            // Gradient icon box
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                      color: gradient[1].withValues(alpha: 0.38),
                      blurRadius: 14,
                      offset: const Offset(0, 5)),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 16),
            // Text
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
                    const SizedBox(height: 3),
                    Text(description,
                        style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: const Color(0xFF94A3B8),
                            height: 1.45)),
                  ]),
            ),
            const SizedBox(width: 10),
            // Arrow chip
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: gradient[1]),
            ),
          ]),
        ),
      ),
    );
  }
}
