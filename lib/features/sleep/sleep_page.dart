import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../progress/sleep_analysis_page.dart';
import '../predictive/predictive_analysis_page.dart';
import '../../providers/daily_log_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/sleep_insights_provider.dart';

class SleepPage extends ConsumerStatefulWidget {
  const SleepPage({super.key});

  @override
  ConsumerState<SleepPage> createState() => _SleepPageState();
}

// Which entry method the user has chosen this session:
// null = none yet, 'time' = bed/wake used, 'hours' = preset used
enum _SleepMethod { time, hours }

class _SleepPageState extends ConsumerState<SleepPage> {
  _SleepMethod? _method;   // locked once the user taps anything
  double? _selectedPreset;

  bool _bedTimeLogged = false;
  bool _wakeTimeLogged = false;
  String _bedTime = '--:--';
  String _wakeTime = '--:--';
  bool _profileBedLogged = false;
  bool _profileWakeLogged = false;
  bool _isSaving = false;

  // ── time-parsing helpers ───────────────────────────────────────────────
  /// Parse "H:MM AM/PM" or "HH:MM" to total minutes from midnight. -1 on fail.
  int _toMinutes(String t) {
    t = t.trim();
    final ampm = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
        .firstMatch(t);
    if (ampm != null) {
      int h  = int.parse(ampm.group(1)!);
      final mi = int.parse(ampm.group(2)!);
      final p  = ampm.group(3)!.toUpperCase();
      if (p == 'PM' && h != 12) h += 12;
      if (p == 'AM' && h == 12) h = 0;
      return h * 60 + mi;
    }
    final h24 = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(t);
    if (h24 != null) {
      return int.parse(h24.group(1)!) * 60 + int.parse(h24.group(2)!);
    }
    return -1;
  }

  /// Format total minutes as "H:MM AM/PM".
  String _fromMinutes(int total) {
    total = total % (24 * 60);
    if (total < 0) total += 24 * 60;
    final h24 = total ~/ 60;
    final mi  = total % 60;
    final period = h24 < 12 ? 'AM' : 'PM';
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    return '$h12:${mi.toString().padLeft(2, '0')} $period';
  }

  /// After setting one time, try to auto-compute the missing one from hours.
  void _tryAutoCompute() {
    if (_bedTimeLogged && !_wakeTimeLogged && _selectedPreset != null) {
      final bed = _toMinutes(_bedTime);
      if (bed >= 0) {
        final wakeStr = _fromMinutes(bed + (_selectedPreset! * 60).round());
        setState(() { _wakeTimeLogged = true; _wakeTime = wakeStr; });
      }
    } else if (_wakeTimeLogged && !_bedTimeLogged && _selectedPreset != null) {
      final wake = _toMinutes(_wakeTime);
      if (wake >= 0) {
        final bedStr = _fromMinutes(wake - (_selectedPreset! * 60).round());
        setState(() { _bedTimeLogged = true; _bedTime = bedStr; });
      }
    }
  }

  /// True when the time-entry section should be locked out.
  bool get _timeLocked => _method == _SleepMethod.hours;
  /// True when the preset/hours section should be locked out.
  bool get _hoursLocked => _method == _SleepMethod.time;

  @override
  void initState() {
    super.initState();
    // Fetch today's log. For sleep we use the provider-null signal as the
    // new-day indicator: if the backend has no entry for today, the form
    // starts completely empty (method lock released, times cleared).
    Future.microtask(() async {
      await ref.read(dailyLogProvider.notifier).fetchToday();
      _syncFromProvider();
      // Load AI insights in background — page stays usable while LLM responds
      ref.read(sleepInsightsProvider.notifier).loadInsights();
    });
  }

  /// If the provider returned null (no sleep log for today yet), reset all
  /// local state so the form is blank for a new day's entry.
  void _syncFromProvider() {
    final log = ref.read(dailyLogProvider).valueOrNull;
    if (log == null) {
      // New day or never logged — reset everything
      setState(() {
        _method           = null;
        _selectedPreset   = null;
        _bedTimeLogged    = false;
        _wakeTimeLogged   = false;
        _bedTime          = '--:--';
        _wakeTime         = '--:--';
        _profileBedLogged  = false;
        _profileWakeLogged = false;
      });
    }
    // If a log exists, the build() method already reads from the provider,
    // so no additional state sync is needed here.
  }

  String _nowTimeString() {
    final now = TimeOfDay.now();
    final h = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final period = now.period == DayPeriod.am ? 'AM' : 'PM';
    final m = now.minute.toString().padLeft(2, '0');
    return '$h:$m $period';
  }

  void _logBedTime() {
    if (_timeLocked) return;
    final t = _nowTimeString();
    setState(() { _method = _SleepMethod.time; _bedTimeLogged = true; _bedTime = t; });
    _tryAutoCompute();
    _showSnack('Bed time logged at $t');
    _trySaveSleepTime();
  }

  void _logWakeTime() {
    if (_timeLocked) return;
    final t = _nowTimeString();
    setState(() { _method = _SleepMethod.time; _wakeTimeLogged = true; _wakeTime = t; });
    _tryAutoCompute();
    _showSnack('Wake time logged at $t');
    _trySaveSleepTime();
  }

  void _logProfileBed() {
    if (_timeLocked) return;
    final t = ref.read(userProfileProvider)?.targets;
    final profileBedTime = t?.sleepTime ?? '10:00 PM';
    setState(() {
      _method = _SleepMethod.time;
      _profileBedLogged = true;
      _bedTimeLogged = true;
      _bedTime = profileBedTime;
    });
    _tryAutoCompute();
    _showSnack('Bed time set to $profileBedTime from your profile');
    _trySaveSleepTime();
  }

  void _logProfileWake() {
    if (_timeLocked) return;
    final t = ref.read(userProfileProvider)?.targets;
    final profileWakeTime = t?.wakeTime ?? '6:00 AM';
    setState(() {
      _method = _SleepMethod.time;
      _profileWakeLogged = true;
      _wakeTimeLogged = true;
      _wakeTime = profileWakeTime;
    });
    _tryAutoCompute();
    _showSnack('Wake time set to $profileWakeTime from your profile');
    _trySaveSleepTime();
  }

  /// Called after bed or wake is set — if both are now present, save to backend.
  void _trySaveSleepTime() {
    if (_bedTimeLogged && _wakeTimeLogged && !_isSaving) {
      _saveSleep(entryMode: 'time', bedTime: _bedTime, wakeTime: _wakeTime);
    }
  }

  void _logPreset(double hours) {
    if (_hoursLocked) return;
    setState(() { _method = _SleepMethod.hours; _selectedPreset = hours; });
    _showSnack('${hours.toStringAsFixed(1)} hrs sleep logged!');
    _saveSleep(entryMode: 'notification', hours: hours, source: 'notification');
  }

  Future<void> _saveSleep({
    required String entryMode,
    String? bedTime,
    String? wakeTime,
    double? hours,
    String source = 'manual',
  }) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final ok = await ref.read(dailyLogProvider.notifier).logSleep(
        entryMode: entryMode,
        bedTime:   bedTime,
        wakeTime:  wakeTime,
        hours:     hours,
        source:    source,
      );
      if (mounted) {
        _showSnack(ok ? '✓ Sleep saved to backend' : '⚠ Could not save sleep (already logged today?)');
      }
    } catch (_) {
      if (mounted) _showSnack('⚠ Sleep save failed');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.poppins(fontSize: 14)),
        backgroundColor: const Color(0xFF8B5CF6),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _getScoreLabel(double hours, double goal) {
    final pct = (hours / goal * 100).round();
    if (pct >= 90) return 'Excellent';
    if (pct >= 70) return 'Good';
    if (pct >= 50) return 'Fair';
    return 'Poor';
  }

  Color _getScoreColor(double hours, double goal) {
    final pct = hours / goal;
    if (pct >= 0.9) return const Color(0xFF22C55E);
    if (pct >= 0.7) return const Color(0xFF0EA5A4);
    if (pct >= 0.5) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  @override
  Widget build(BuildContext context) {
    // ── Real data from providers ──────────────────────────────────────────
    final profile   = ref.watch(userProfileProvider);
    final targets   = profile?.targets;
    final sleepGoal = targets?.sleepTargetHours ?? 8.0;
    final profileBedTime  = targets?.sleepTime ?? '10:00 PM';
    final profileWakeTime = targets?.wakeTime  ?? '6:00 AM';

    final logState  = ref.watch(dailyLogProvider);
    final todayLog  = logState.valueOrNull;
    final sleepLog  = todayLog?.sleep;
    // Actual hours from backend log, else show 0 until logged
    final sleepHours = sleepLog?.hours ?? 0.0;
    // If already logged, pre-populate times
    final displayBedTime  = sleepLog?.bedTime  ?? (_bedTimeLogged  ? _bedTime  : '--:--');
    final displayWakeTime = sleepLog?.wakeTime ?? (_wakeTimeLogged ? _wakeTime : '--:--');
    final alreadyLogged   = sleepLog != null;

    final double progress = (sleepHours / sleepGoal).clamp(0.0, 1.0);
    final int scorePct = (progress * 100).round();
    final List<double> presets = [6.0, 6.5, 7.0, 7.5, 8.0, 9.0];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Sleep Tracker',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1E293B),
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sleep Overview Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF8B5CF6), Color(0xFF6366F1)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF8B5CF6).withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.nightlight_round,
                          color: Colors.white, size: 24),
                      const SizedBox(width: 8),
                      Text(
                        'Last Night\'s Sleep',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          color: Colors.white.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        sleepHours.toStringAsFixed(1),
                        style: GoogleFonts.poppins(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          height: 1,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8, left: 4),
                        child: Text(
                          '/ ${sleepGoal.toStringAsFixed(0)} hrs',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _getScoreLabel(sleepHours, sleepGoal),
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor:
                          Colors.white.withValues(alpha: 0.3),
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(Colors.white),
                      minHeight: 10,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sleep score: $scorePct%',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Log Times — tap to register current time
            _sectionHeader(Icons.schedule_rounded, 'Log Times', const Color(0xFF8B5CF6)),
            const SizedBox(height: 4),
            if (_timeLocked)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(Icons.lock_rounded, size: 14, color: Color(0xFFF59E0B)),
                    const SizedBox(width: 6),
                    Text(
                      'Using hours method — time entry disabled',
                      style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFFF59E0B)),
                    ),
                  ],
                ),
              )
            else
              const SizedBox(height: 8),

            Opacity(
              opacity: _timeLocked ? 0.35 : 1.0,
              child: IgnorePointer(
                ignoring: _timeLocked,
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _buildTimeCard(
                            icon: Icons.bedtime_rounded,
                            label: 'Bed Time',
                            time: displayBedTime,
                            logged: _bedTimeLogged || alreadyLogged,
                            onTap: _logBedTime,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTimeCard(
                            icon: Icons.wb_sunny_rounded,
                            label: 'Wake Time',
                            time: displayWakeTime,
                            logged: _wakeTimeLogged || alreadyLogged,
                            onTap: _logWakeTime,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _sectionHeader(Icons.person_outline_rounded, 'Your Sleep Schedule', const Color(0xFF6366F1)),
                    const SizedBox(height: 6),
                    Text(
                      'Tap to confirm your usual sleep & wake times',
                      style: GoogleFonts.poppins(fontSize: 13, color: const Color(0xFF94A3B8)),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(child: _buildProfileTimeCard(
                          icon: Icons.bedtime_outlined,
                          label: 'Sleep Time',
                          time: profileBedTime,
                          confirmed: _profileBedLogged,
                          onTap: _logProfileBed,
                        )),
                        const SizedBox(width: 12),
                        Expanded(child: _buildProfileTimeCard(
                          icon: Icons.wb_twilight_rounded,
                          label: 'Wake Time',
                          time: profileWakeTime,
                          confirmed: _profileWakeLogged,
                          onTap: _logProfileWake,
                        )),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 28),

            // Quick Sleep Log presets
            _sectionHeader(Icons.touch_app_rounded, 'Quick Sleep Log', const Color(0xFF8B5CF6)),
            const SizedBox(height: 4),
            if (_hoursLocked)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(Icons.lock_rounded, size: 14, color: Color(0xFFF59E0B)),
                    const SizedBox(width: 6),
                    Text(
                      'Using time method — preset entry disabled',
                      style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFFF59E0B)),
                    ),
                  ],
                ),
              )
            else
              const SizedBox(height: 8),

            Opacity(
              opacity: _hoursLocked ? 0.35 : 1.0,
              child: IgnorePointer(
                ignoring: _hoursLocked,
                child: Column(
                  children: [
                    Text(
                      'Tap to log your sleep duration',
                      style: GoogleFonts.poppins(fontSize: 13, color: const Color(0xFF94A3B8)),
                    ),
                    const SizedBox(height: 14),
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.55,
                      children: presets.map((h) => _buildPresetTile(h)).toList(),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── AI Sleep Insights ────────────────────────────────────────────
            _buildAiInsightsSection(),

            // Predictive Analysis button
            SizedBox(
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4F46E5), Color(0xFF8B5CF6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const PredictiveAnalysisPage())),
                  icon: const Icon(Icons.insights_rounded,
                      size: 18, color: Colors.white),
                  label: Text('Predictive Analysis',
                      style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // View Health Analytics button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const SleepAnalysisPage())),

                icon: const Icon(Icons.analytics_rounded, size: 18),
                label: Text('View Health Analytics',
                    style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF8B5CF6),
                  side: const BorderSide(color: Color(0xFF8B5CF6), width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeCard({
    required IconData icon,
    required String label,
    required String time,
    required bool logged,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: logged
              ? const Color(0xFF8B5CF6).withValues(alpha: 0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: logged
                ? const Color(0xFF8B5CF6).withValues(alpha: 0.45)
                : Colors.grey.shade200,
            width: logged ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: logged
                    ? const Color(0xFF8B5CF6).withValues(alpha: 0.12)
                    : const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: Icon(
                logged ? Icons.check_circle_rounded : icon,
                color: logged
                    ? const Color(0xFF8B5CF6)
                    : const Color(0xFF94A3B8),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: const Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    time,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: logged
                          ? const Color(0xFF8B5CF6)
                          : const Color(0xFF94A3B8),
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

  Widget _buildPresetTile(double hours) {
    final bool isSelected = _selectedPreset == hours;
    final profile = ref.watch(userProfileProvider);
    final double sleepGoal = profile?.targets.sleepTargetHours ?? 8.0;
    final Color color = _getScoreColor(hours, sleepGoal);
    return GestureDetector(
      onTap: () => _logPreset(hours),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.12) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? color.withValues(alpha: 0.2)
                  : Colors.black.withValues(alpha: 0.03),
              blurRadius: isSelected ? 10 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${hours.toStringAsFixed(hours % 1 == 0 ? 0 : 1)} hr',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isSelected ? color : const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? color.withValues(alpha: 0.15)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _getScoreLabel(hours, sleepGoal),
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? color : const Color(0xFF94A3B8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // AI Sleep Insights section
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildAiInsightsSection() {
    final aiState = ref.watch(sleepInsightsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(Icons.auto_awesome_rounded, 'AI Sleep Insights',
            const Color(0xFF8B5CF6)),
        const SizedBox(height: 14),

        if (aiState.isLoading) ...
          [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: const Column(
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF8B5CF6)),
                    strokeWidth: 2.5,
                  ),
                  SizedBox(height: 16),
                  Text('Generating sleep insights…',
                      style: TextStyle(
                          color: Color(0xFF94A3B8), fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ]
        else if (aiState.error != null) ...
          [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F3FF),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: const Color(0xFFDDD6FE).withValues(alpha: 0.8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          color: Color(0xFF8B5CF6), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'AI insights unavailable right now.',
                          style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF5B21B6)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'We couldn\'t fetch personalised sleep insights. This could be a temporary issue.',
                    style: GoogleFonts.poppins(
                        fontSize: 12, color: const Color(0xFF7C3AED)),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 36,
                    child: OutlinedButton.icon(
                      onPressed: () => ref
                          .read(sleepInsightsProvider.notifier)
                          .refresh(),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: Text('Try again',
                          style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF8B5CF6),
                        side: const BorderSide(color: Color(0xFF8B5CF6)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ]
        else if (aiState.insights != null) ...
          [
            // AI Advice card (purple gradient)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF8B5CF6), Color(0xFF6366F1)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF8B5CF6).withValues(alpha: 0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  )
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.psychology_rounded,
                          color: Colors.white, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        'Personalised Advice',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    aiState.insights!.aiAdvice,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.93),
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Root Cause card (amber)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: const Color(0xFFFBBF24).withValues(alpha: 0.5),
                    width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.search_rounded,
                        color: Color(0xFFF59E0B), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Root Cause',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF92400E),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          aiState.insights!.rootCause,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: const Color(0xFF78350F),
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Trend Analysis card (teal)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: const Color(0xFF34D399).withValues(alpha: 0.5),
                    width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF10B981).withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.trending_up_rounded,
                        color: Color(0xFF059669), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '7-Day Trend',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF065F46),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          aiState.insights!.trendAnalysis,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: const Color(0xFF064E3B),
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Tonight's Tips section
            if (aiState.insights!.tips.isNotEmpty) ...
              [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF8B5CF6).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.tips_and_updates_rounded,
                              color: Color(0xFF8B5CF6), size: 18),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Tonight\'s Tips',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: () => ref
                          .read(sleepInsightsProvider.notifier)
                          .refresh(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF8B5CF6).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.refresh_rounded,
                                size: 14, color: Color(0xFF8B5CF6)),
                            const SizedBox(width: 4),
                            Text(
                              'Refresh',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF8B5CF6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Column(
                    children:
                        List.generate(aiState.insights!.tips.length, (i) {
                      final tip = aiState.insights!.tips[i];
                      final isLast = i == aiState.insights!.tips.length - 1;
                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF8B5CF6)
                                        .withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${i + 1}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF8B5CF6),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    tip,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      color: const Color(0xFF374151),
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!isLast)
                            const Divider(
                                height: 1, indent: 56, endIndent: 16),
                        ],
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 20),
              ],
          ],
      ],
    );
  }

  Widget _sectionHeader(IconData icon, String title, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileTimeCard({
    required IconData icon,
    required String label,
    required String time,
    required bool confirmed,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: confirmed
              ? const Color(0xFF6366F1).withValues(alpha: 0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: confirmed
                ? const Color(0xFF6366F1)
                : Colors.grey.shade200,
            width: confirmed ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: confirmed
                  ? const Color(0xFF6366F1).withValues(alpha: 0.15)
                  : Colors.black.withValues(alpha: 0.03),
              blurRadius: confirmed ? 12 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: confirmed
                    ? const Color(0xFF6366F1).withValues(alpha: 0.15)
                    : const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: Icon(icon,
                  color: confirmed
                      ? const Color(0xFF6366F1)
                      : const Color(0xFF94A3B8),
                  size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: const Color(0xFF94A3B8),
                          fontWeight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(time,
                      style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: confirmed
                              ? const Color(0xFF6366F1)
                              : const Color(0xFF1E293B))),
                ],
              ),
            ),
            if (confirmed)
              const Icon(Icons.check_circle_rounded,
                  color: Color(0xFF6366F1), size: 18)
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('Confirm',
                    style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF6366F1))),
              ),
          ],
        ),
      ),
    );
  }
}
