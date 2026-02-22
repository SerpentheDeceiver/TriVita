import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../providers/user_provider.dart';
import '../../providers/daily_log_provider.dart';
import '../../models/user_profile.dart';
import '../nutrition/nutrition_page.dart';
import '../hydration/hydration_page.dart';
import '../sleep/sleep_page.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage>
    with TickerProviderStateMixin {
  // Score animation
  late AnimationController _scoreController;
  late Animation<double> _scoreAnimation;
  int _lastAnimatedScore = -1;

  // Page fade-in
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Quote rotation
  final List<String> healthQuotes = [
    "Take care of your body — it's the only place you have to live.",
    "Health is not valued until sickness comes.",
    "A healthy outside starts from the inside.",
    "Your body hears everything your mind says.",
    "Small steps every day lead to big results.",
    "Invest in yourself — health is your greatest wealth.",
    "Sleep. Hydrate. Nourish. Repeat.",
    "Progress, not perfection, is the goal.",
    "Every sip of water is a gift to your future self.",
    "Rest is not laziness — it's recovery.",
  ];
  int _currentQuoteIndex = 0;

  @override
  void initState() {
    super.initState();

    _scoreController = AnimationController(
      duration: const Duration(milliseconds: 1600),
      vsync: this,
    );
    _scoreAnimation =
        Tween<double>(begin: 0, end: 0).animate(_scoreController);

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _fadeController.forward();

    Future.delayed(const Duration(seconds: 6), _rotateQuote);
    Future.microtask(
        () => ref.read(dailyLogProvider.notifier).fetchToday());
  }

  void _maybeAnimateScore(int newScore) {
    if (newScore == _lastAnimatedScore) return;
    _lastAnimatedScore = newScore;
    _scoreAnimation = Tween<double>(begin: 0, end: newScore.toDouble())
        .animate(CurvedAnimation(
      parent: _scoreController,
      curve: Curves.easeOutCubic,
    ));
    _scoreController.forward(from: 0);
  }

  void _rotateQuote() {
    if (mounted) {
      setState(() {
        _currentQuoteIndex = (_currentQuoteIndex + 1) % healthQuotes.length;
      });
      Future.delayed(const Duration(seconds: 6), _rotateQuote);
    }
  }

  @override
  void dispose() {
    _scoreController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String _getGreetingEmoji() {
    final hour = DateTime.now().hour;
    if (hour < 12) return '☀️';
    if (hour < 17) return '🌤️';
    return '🌙';
  }

  Color _getScoreColor(double score) {
    if (score <= 40) return const Color(0xFFEF4444);
    if (score <= 70) return const Color(0xFFF59E0B);
    if (score <= 90) return const Color(0xFF0EA5A4);
    return const Color(0xFF22C55E);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final targets = profile?.targets ?? ComputedTargets.defaults;

    final double calorieGoal = targets.calorieTarget.toDouble();
    final double waterGoal = targets.waterTargetMl.toDouble();
    final double sleepGoal = targets.sleepTargetHours;

    final String userName = (profile?.name.isNotEmpty == true)
        ? profile!.name
        : (FirebaseAuth.instance.currentUser?.displayName?.isNotEmpty == true
            ? FirebaseAuth.instance.currentUser!.displayName!
            : 'You');

    final todayLog = ref.watch(dailyLogProvider).valueOrNull;
    final double calories = todayLog?.nutrition?.totals.calories ?? 0;
    final double waterMl = (todayLog?.hydration?.totalMl ?? 0).toDouble();
    final double sleepHours = todayLog?.sleep?.hours ?? 0;
    final int wellnessScore = todayLog?.scores.wellness ?? 0;
    _maybeAnimateScore(wellnessScore);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Center(
              child: ConstrainedBox(
                // ── Web-responsive: cap at 480px, mobile fills screen ──
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── Greeting Card ──────────────────────────────────
                      _GreetingCard(
                        greeting: _getGreeting(),
                        greetingEmoji: _getGreetingEmoji(),
                        userName: userName,
                        quote: healthQuotes[_currentQuoteIndex],
                      ),
                      const SizedBox(height: 20),

                      // ── Wellness Score Card ────────────────────────────
                      _WellnessScoreCard(
                        scoreAnimation: _scoreAnimation,
                        score: wellnessScore,
                        getScoreColor: _getScoreColor,
                      ),
                      const SizedBox(height: 20),

                      // ── Daily Targets ──────────────────────────────────
                      _DailyTargetsCard(
                        targets: targets,
                        profile: profile,
                      ),
                      const SizedBox(height: 24),

                      // ── Section Title ──────────────────────────────────
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 14),
                        child: Text(
                          "Today's Goals",
                          style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).brightness == Brightness.dark 
                                ? const Color(0xFFE8F5E9) 
                                : const Color(0xFF1E293B),
                          ),
                        ),
                      ),

                      // ── Task Cards ─────────────────────────────────────
                      TaskCard(
                        icon: Icons.restaurant_rounded,
                        iconColor: const Color(0xFFEF4444),
                        iconBgColor: const Color(0xFFFFEDED),
                        title: 'Nutrition',
                        subtitle: '$calories / $calorieGoal kcal',
                        progress: calories / calorieGoal,
                        progressColor: const Color(0xFFEF4444),
                        primaryButtonText: 'Log Meal',
                        secondaryButtonText: 'View Meal Plan',
                        onPrimaryTap: () =>
                            _navigateToPage(context, 'Nutrition'),
                        onSecondaryTap: () =>
                            _navigateToPage(context, 'Nutrition'),
                        onCardTap: () =>
                            _navigateToPage(context, 'Nutrition'),
                      ),
                      const SizedBox(height: 14),
                      TaskCard(
                        icon: Icons.water_drop_rounded,
                        iconColor: const Color(0xFF3B82F6),
                        iconBgColor: const Color(0xFFEBF5FF),
                        title: 'Hydration',
                        subtitle: '${waterMl.toInt()} / ${waterGoal.toInt()} ml',
                        progress: waterMl / waterGoal,
                        progressColor: const Color(0xFF3B82F6),
                        primaryButtonText: 'Log Water',
                        onPrimaryTap: () =>
                            _navigateToPage(context, 'Hydration'),
                        onCardTap: () =>
                            _navigateToPage(context, 'Hydration'),
                      ),
                      const SizedBox(height: 14),
                      TaskCard(
                        icon: Icons.nightlight_round,
                        iconColor: const Color(0xFF8B5CF6),
                        iconBgColor: const Color(0xFFF3EDFF),
                        title: 'Sleep',
                        subtitle: '$sleepHours / $sleepGoal hours',
                        progress: sleepHours / sleepGoal,
                        progressColor: const Color(0xFF8B5CF6),
                        primaryButtonText: 'Log Sleep',
                        onPrimaryTap: () =>
                            _navigateToPage(context, 'Sleep'),
                        onCardTap: () =>
                            _navigateToPage(context, 'Sleep'),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToPage(BuildContext context, String pageName) {
    Widget page;
    switch (pageName) {
      case 'Nutrition':
        page = const NutritionPage();
        break;
      case 'Hydration':
        page = const HydrationPage();
        break;
      case 'Sleep':
        page = const SleepPage();
        break;
      default:
        page = PlaceholderPage(title: pageName);
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => page),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Greeting Card
// ─────────────────────────────────────────────────────────────────────────────
class _GreetingCard extends StatelessWidget {
  final String greeting;
  final String greetingEmoji;
  final String userName;
  final String quote;

  const _GreetingCard({
    required this.greeting,
    required this.greetingEmoji,
    required this.userName,
    required this.quote,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Accent pill
              Container(
                width: 4,
                height: 52,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Theme.of(context).primaryColor, Theme.of(context).colorScheme.secondary],
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          greetingEmoji,
                          style: const TextStyle(fontSize: 15),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          greeting,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Theme.of(context).brightness == Brightness.dark 
                                ? const Color(0xFF8EAD91) 
                                : const Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hello, $userName! 👋',
                      style: GoogleFonts.poppins(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).brightness == Brightness.dark 
                            ? const Color(0xFFE8F5E9) 
                            : const Color(0xFF1E293B),
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              // Date chip
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark 
                      ? const Color(0xFF2E3D2F) 
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _todayLabel(),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).brightness == Brightness.dark 
                        ? const Color(0xFF8EAD91) 
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // ── Motivational Quote ─────────────────────────────────────────
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFF0FDFC), Color(0xFFEFF6FF)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.2)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('✨',
                    style: TextStyle(fontSize: 15)),
                const SizedBox(width: 10),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 600),
                    transitionBuilder: (child, animation) =>
                        FadeTransition(opacity: animation, child: child),
                    child: Text(
                      quote,
                      key: ValueKey<String>(quote),
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        color: Theme.of(context).brightness == Brightness.dark 
                            ? const Color(0xFF8EAD91) 
                            : const Color(0xFF334155),
                        fontStyle: FontStyle.italic,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _todayLabel() {
    final now = DateTime.now();
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return '${now.day} ${months[now.month - 1]}';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Wellness Score Card  – full-width, centered, glow, animated
// ─────────────────────────────────────────────────────────────────────────────
class _WellnessScoreCard extends StatelessWidget {
  final Animation<double> scoreAnimation;
  final int score;
  final Color Function(double) getScoreColor;

  const _WellnessScoreCard({
    required this.scoreAnimation,
    required this.score,
    required this.getScoreColor,
  });

  String _getMessage(int s) {
    if (s == 0) return 'Log your day to see your score!';
    if (s <= 40) return "Let's work on improving your health!";
    if (s <= 70) return 'Good effort — keep pushing forward!';
    if (s <= 90) return 'Great job! You\'re almost there!';
    return 'Outstanding! You\'re crushing it! 🎉';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Header row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.favorite_rounded,
                    color: Theme.of(context).primaryColor, size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                "Today's Wellness Score",
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).brightness == Brightness.dark 
                      ? const Color(0xFFE8F5E9) 
                      : const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // ── Animated Circle ─────────────────────────────────────────
          AnimatedBuilder(
            animation: scoreAnimation,
            builder: (context, _) {
              final currentScore = scoreAnimation.value.toInt();
              final color = getScoreColor(currentScore.toDouble());
              final showGlow = score > 70;

              return Column(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // Glow layer (only when score > 70)
                      if (showGlow)
                        Container(
                          width: 212,
                          height: 212,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: color.withValues(alpha: 0.22),
                                blurRadius: 32,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                        ),

                      // Background track
                      SizedBox(
                        width: 200,
                        height: 200,
                        child: CustomPaint(
                          painter: _CircleTrackPainter(
                            progress: currentScore / 100,
                            trackColor: const Color(0xFFE2E8F0),
                            fillColor: color,
                            strokeWidth: 14,
                          ),
                        ),
                      ),

                      // Score text
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$currentScore',
                            style: GoogleFonts.poppins(
                              fontSize: 62,
                              fontWeight: FontWeight.bold,
                              color: color,
                              height: 1.0,
                            ),
                          ),
                          Text(
                            'out of 100',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Theme.of(context).brightness == Brightness.dark 
                                  ? const Color(0xFF8EAD91) 
                                  : const Color(0xFF94A3B8),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Score message chip
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 9),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                          color: color.withValues(alpha: 0.25), width: 1.2),
                    ),
                    child: Text(
                      _getMessage(currentScore),
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 24),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 18),

          // ── Sub-score hint row ───────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ScoreHint(
                  label: 'Sleep',
                  icon: Icons.nightlight_round,
                  color: const Color(0xFF8B5CF6)),
              _ScoreHint(
                  label: 'Hydration',
                  icon: Icons.water_drop_rounded,
                  color: const Color(0xFF3B82F6)),
              _ScoreHint(
                  label: 'Nutrition',
                  icon: Icons.restaurant_rounded,
                  color: const Color(0xFFEF4444)),
            ],
          ),
        ],
      ),
    );
  }
}

// Small hint widget showing which pillars feed the score
class _ScoreHint extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  const _ScoreHint(
      {required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            color: const Color(0xFF64748B),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// Custom painter for the score circle (anti-aliased, rounded caps)
class _CircleTrackPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color fillColor;
  final double strokeWidth;

  _CircleTrackPainter({
    required this.progress,
    required this.trackColor,
    required this.fillColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Full track
    canvas.drawCircle(center, radius, trackPaint);

    // Filled arc
    final sweepAngle = 2 * pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      sweepAngle,
      false,
      fillPaint,
    );
  }

  @override
  bool shouldRepaint(_CircleTrackPainter old) =>
      old.progress != progress || old.fillColor != fillColor;
}

// ─────────────────────────────────────────────────────────────────────────────
// Daily Targets Card (unchanged logic, cleaner layout)
// ─────────────────────────────────────────────────────────────────────────────
class _DailyTargetsCard extends StatelessWidget {
  final ComputedTargets targets;
  final UserProfile? profile;

  const _DailyTargetsCard({required this.targets, required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.track_changes_rounded,
                  color: Color(0xFF2E7D32), size: 20),
              const SizedBox(width: 8),
              Text('Your Daily Targets',
                  style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).brightness == Brightness.dark 
                          ? const Color(0xFFE8F5E9) 
                          : const Color(0xFF1E293B))),
              const Spacer(),
              if (profile != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Color(0xFF2E7D32).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('Personalised',
                      style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).brightness == Brightness.dark 
                              ? const Color(0xFF66BB6A) 
                              : const Color(0xFF2E7D32))),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _TargetTile(
                icon: Icons.local_fire_department_rounded,
                color: const Color(0xFFEF4444),
                label: 'Calories',
                value: '${targets.calorieTarget} kcal',
              ),
              _TargetTile(
                icon: Icons.water_drop_rounded,
                color: const Color(0xFF3B82F6),
                label: 'Water',
                value: '${targets.waterTargetMl} ml',
              ),
              _TargetTile(
                icon: Icons.fitness_center_rounded,
                color: const Color(0xFF10B981),
                label: 'Protein',
                value: '${targets.proteinTargetG} g',
              ),
              _TargetTile(
                icon: Icons.nightlight_round,
                color: const Color(0xFF8B5CF6),
                label: 'Sleep',
                value:
                    '${targets.sleepTargetHours.toStringAsFixed(0)} hrs',
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              const Icon(Icons.bedtime_outlined,
                  size: 14, color: Color(0xFF8B5CF6)),
              const SizedBox(width: 4),
              Text('Bed: ${targets.sleepTime}',
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: Theme.of(context).brightness == Brightness.dark 
                          ? const Color(0xFF8EAD91) 
                          : const Color(0xFF64748B))),
              const SizedBox(width: 16),
              const Icon(Icons.wb_sunny_outlined,
                  size: 14, color: Color(0xFFF59E0B)),
              const SizedBox(width: 4),
              Text('Wake: ${targets.wakeTime}',
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: Theme.of(context).brightness == Brightness.dark 
                          ? const Color(0xFF8EAD91) 
                          : const Color(0xFF64748B))),
              const Spacer(),
              Flexible(
                child: Text(
                  'BMR ${targets.bmr} • TDEE ${targets.tdee}',
                  style: GoogleFonts.poppins(
                      fontSize: 11, color: Theme.of(context).brightness == Brightness.dark 
                          ? const Color(0xFF8EAD91) 
                          : const Color(0xFF94A3B8)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (targets.targetWeightChangeKg > 0) ...[
            const Divider(height: 16),
            Row(
              children: [
                Icon(
                  profile?.weightGoal == 'increase'
                      ? Icons.trending_up_rounded
                      : Icons.trending_down_rounded,
                  size: 14,
                  color: profile?.weightGoal == 'increase'
                      ? const Color(0xFF10B981)
                      : const Color(0xFFEF4444),
                ),
                const SizedBox(width: 4),
                Text(
                  '${profile?.weightGoal == 'increase' ? 'Gain' : 'Lose'} '
                  '${targets.targetWeightChangeKg.toStringAsFixed(1)} kg',
                  style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: profile?.weightGoal == 'increase'
                          ? const Color(0xFF10B981)
                          : const Color(0xFFEF4444)),
                ),
                const SizedBox(width: 8),
                Text('in ${targets.timelineWeeks} weeks',
                    style: GoogleFonts.poppins(
                        fontSize: 12, color: Theme.of(context).brightness == Brightness.dark 
                        ? const Color(0xFF8EAD91) 
                        : const Color(0xFF64748B))),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Welcome Card (kept as public class for backward compat, now delegates)
// ─────────────────────────────────────────────────────────────────────────────
class WelcomeCard extends StatelessWidget {
  final String greeting;
  final String userName;
  final String quote;

  const WelcomeCard({
    super.key,
    required this.greeting,
    required this.userName,
    required this.quote,
  });

  @override
  Widget build(BuildContext context) {
    return _GreetingCard(
      greeting: greeting,
      greetingEmoji: '👋',
      userName: userName,
      quote: quote,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// WellnessScoreCard  (public alias kept for backward compat)
// ─────────────────────────────────────────────────────────────────────────────
class WellnessScoreCard extends StatelessWidget {
  final Animation<double> scoreAnimation;
  final int score;
  final Color Function(double) getScoreColor;

  const WellnessScoreCard({
    super.key,
    required this.scoreAnimation,
    required this.score,
    required this.getScoreColor,
  });

  @override
  Widget build(BuildContext context) {
    return _WellnessScoreCard(
      scoreAnimation: scoreAnimation,
      score: score,
      getScoreColor: getScoreColor,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Task Card – unchanged logic, kept as-is
// ─────────────────────────────────────────────────────────────────────────────
class TaskCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String title;
  final String subtitle;
  final double progress;
  final Color progressColor;
  final String primaryButtonText;
  final String? secondaryButtonText;
  final VoidCallback onPrimaryTap;
  final VoidCallback? onSecondaryTap;
  final VoidCallback onCardTap;

  const TaskCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.progressColor,
    required this.primaryButtonText,
    this.secondaryButtonText,
    required this.onPrimaryTap,
    this.onSecondaryTap,
    required this.onCardTap,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = (progress * 100).clamp(0, 100).toInt();

    return GestureDetector(
      onTap: onCardTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: iconColor, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).brightness == Brightness.dark 
                              ? const Color(0xFFE8F5E9) 
                              : const Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Theme.of(context).brightness == Brightness.dark 
                              ? const Color(0xFF8EAD91) 
                              : Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '$percentage%',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: progressColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 1000),
              curve: Curves.easeOutCubic,
              tween: Tween<double>(begin: 0, end: progress.clamp(0, 1)),
              builder: (context, value, child) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: value,
                    backgroundColor: Colors.grey.shade200,
                    color: progressColor,
                    minHeight: 8,
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: onPrimaryTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: progressColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      primaryButtonText,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                if (secondaryButtonText != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onSecondaryTap,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: progressColor,
                        side: BorderSide(color: progressColor, width: 1.5),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        secondaryButtonText!,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Target Tile helper
// ─────────────────────────────────────────────────────────────────────────────
class _TargetTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _TargetTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).brightness == Brightness.dark 
                  ? const Color(0xFFE8F5E9) 
                  : const Color(0xFF1E293B),
            ),
          ),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: Theme.of(context).brightness == Brightness.dark 
                  ? const Color(0xFF8EAD91) 
                  : const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Placeholder Page
// ─────────────────────────────────────────────────────────────────────────────
class PlaceholderPage extends StatelessWidget {
  final String title;
  const PlaceholderPage({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.construction_rounded,
                size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 24),
            Text('$title Page',
                style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1E293B))),
            const SizedBox(height: 8),
            Text('Coming Soon',
                style: GoogleFonts.poppins(
                    fontSize: 16, color: Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }
}
