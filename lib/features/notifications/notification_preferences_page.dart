import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/notification_prefs_provider.dart';
import '../../services/api_service.dart';

class NotificationPreferencesPage extends ConsumerStatefulWidget {
  const NotificationPreferencesPage({super.key});

  @override
  ConsumerState<NotificationPreferencesPage> createState() =>
      _NotificationPreferencesPageState();
}

class _NotificationPreferencesPageState
    extends ConsumerState<NotificationPreferencesPage> {
  NotificationPrefs? _draft;
  bool _saving = false;
  Future<Map<String, dynamic>>? _statusFuture;

  static const _green  = Color(0xFF2E7D32);
  static const _green2 = Color(0xFF43A047);
  static const _bg     = Color(0xFFF1F8F4);

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  void _loadStatus() => setState(() {
        _statusFuture = HealthApiService().getNotificationStatus();
      });

  void _initDraft(NotificationPrefs p) => _draft ??= p;
  void _update(NotificationPrefs p)    => setState(() => _draft = p);

  Future<void> _pickTime(
    String current,
    void Function(String) onPicked,
  ) async {
    final parts   = current.split(':');
    final initial = TimeOfDay(
      hour:   int.tryParse(parts[0]) ?? 8,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) {
      final hh = picked.hour.toString().padLeft(2, '0');
      final mm = picked.minute.toString().padLeft(2, '0');
      onPicked('$hh:$mm');
    }
  }

  Future<void> _save() async {
    if (_draft == null) return;
    setState(() => _saving = true);
    final ok =
        await ref.read(notificationPrefsProvider.notifier).save(_draft!);
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? '✅ Schedule saved — upcoming slots queued for today!'
            : '❌ Save failed — check connection'),
        backgroundColor: ok ? _green : Colors.red,
      ));
      if (ok) _loadStatus();
    }
  }

  // ────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final prefsAsync = ref.watch(notificationPrefsProvider);

    return prefsAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) =>
          Scaffold(body: Center(child: Text('Error: $e'))),
      data: (prefs) {
        _initDraft(prefs);
        final d = _draft!;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final bg = isDark ? const Color(0xFF0A120B) : _bg;
        final cardBg = isDark ? const Color(0xFF141F15) : Colors.white;
        final dividerColor = isDark ? Colors.white12 : Colors.grey.shade200;

        return Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            title: Text(
              'Notification Schedule',
              style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87),
            ),
            centerTitle: true,
            elevation: 0,
            backgroundColor: Colors.transparent,
            iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
            actions: [
              _saving
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  : TextButton.icon(
                      onPressed: _save,
                      icon: const Icon(Icons.save_outlined, color: _green2),
                      label: Text('Save',
                          style: TextStyle(color: _green2)),
                    ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              _infoBanner(isDark),
              const SizedBox(height: 16),

              // ── Master Global Enable ───────────────────────────────────
              _card(
                cardBg: cardBg,
                leftColor: _green,
                child: _ToggleTile(
                  label: 'Global Notifications',
                  icon: Icons.notifications_active_outlined,
                  value: d.globalEnabled,
                  iconBg: _green.withOpacity(0.1),
                  textColor: isDark ? Colors.white : Colors.black87,
                  secondaryColor: Colors.grey,
                  onToggle: (v) => _update(d.copyWith(globalEnabled: v)),
                ),
              ),
              const SizedBox(height: 24),

              // ── Sleep (2) ──────────────────────────────────────────────
              _sectionHeader(
                  '😴  Sleep', 
                  '2 reminders', 
                  const Color(0xFF00796B),
                  enabled: d.sleepEnabled,
                  onToggle: (on) => _update(d.copyWith(
                    sleepEnabled: on,
                    wakeEnabled: on,
                    bedtimeEnabled: on,
                  ))),
              _card(
                cardBg: cardBg,
                leftColor: const Color(0xFF00796B),
                child: Column(children: [
                  _timeTile(
                    isDark: isDark,
                    icon: Icons.wb_sunny_outlined,
                    iconColor: Colors.orange,
                    label: 'Wake Up',
                    sub: 'Tap Yes → logs your wake time',
                    time: d.wakeTime,
                    enabled: d.wakeEnabled,
                    onPicked: (t) => _update(d.copyWith(wakeTime: t)),
                    onToggle: (v) => _update(d.copyWith(wakeEnabled: v)),
                  ),
                  _divider(dividerColor),
                  _timeTile(
                    isDark: isDark,
                    icon: Icons.nightlight_round,
                    iconColor: const Color(0xFF5C6BC0),
                    label: 'Bedtime',
                    sub: 'Tap Yes → logs sleep time',
                    time: d.bedtimeTime,
                    enabled: d.bedtimeEnabled,
                    onPicked: (t) => _update(d.copyWith(bedtimeTime: t)),
                    onToggle: (v) => _update(d.copyWith(bedtimeEnabled: v)),
                  ),
                ]),
              ),
              const SizedBox(height: 16),

              // ── Nutrition (6) ──────────────────────────────────────────
              _sectionHeader(
                  '🍽️  Nutrition', 
                  '6 meal reminders', 
                  const Color(0xFF66BB6A),
                  enabled: d.nutritionEnabled,
                  onToggle: (on) => _update(d.copyWith(
                    nutritionEnabled: on,
                    breakfastEnabled: on,
                    midMorningEnabled: on,
                    lunchEnabled: on,
                    afternoonBreakEnabled: on,
                    dinnerEnabled: on,
                    postDinnerEnabled: on,
                  ))),
              _card(
                cardBg: cardBg,
                leftColor: const Color(0xFF66BB6A),
                child: Column(children: [
                  _timeTile(
                    isDark: isDark,
                    icon: Icons.free_breakfast_rounded,
                    iconColor: Colors.orange,
                    label: 'Breakfast',
                    sub: 'Morning meal log',
                    time: d.breakfastTime,
                    enabled: d.breakfastEnabled,
                    onPicked: (t) => _update(d.copyWith(breakfastTime: t)),
                    onToggle: (v) => _update(d.copyWith(breakfastEnabled: v)),
                  ),
                  _divider(dividerColor),
                  _timeTile(
                    isDark: isDark,
                    icon: Icons.apple_rounded,
                    iconColor: Colors.red,
                    label: 'Mid Morning',
                    sub: 'Mid-morning snack',
                    time: d.midMorningTime,
                    enabled: d.midMorningEnabled,
                    onPicked: (t) => _update(d.copyWith(midMorningTime: t)),
                    onToggle: (v) => _update(d.copyWith(midMorningEnabled: v)),
                  ),
                  _divider(dividerColor),
                  _timeTile(
                    isDark: isDark,
                    icon: Icons.lunch_dining_rounded,
                    iconColor: Colors.green.shade700,
                    label: 'Lunch',
                    sub: 'Midday meal log',
                    time: d.lunchTime,
                    enabled: d.lunchEnabled,
                    onPicked: (t) => _update(d.copyWith(lunchTime: t)),
                    onToggle: (v) => _update(d.copyWith(lunchEnabled: v)),
                  ),
                  _divider(dividerColor),
                  _timeTile(
                    isDark: isDark,
                    icon: Icons.cookie_rounded,
                    iconColor: Colors.brown,
                    label: 'Afternoon Break',
                    sub: 'Afternoon snack',
                    time: d.afternoonBreakTime,
                    enabled: d.afternoonBreakEnabled,
                    onPicked: (t) =>
                        _update(d.copyWith(afternoonBreakTime: t)),
                    onToggle: (v) => _update(d.copyWith(afternoonBreakEnabled: v)),
                  ),
                  _divider(dividerColor),
                  _timeTile(
                    isDark: isDark,
                    icon: Icons.dinner_dining_rounded,
                    iconColor: Colors.deepOrange,
                    label: 'Dinner',
                    sub: 'Evening meal log',
                    time: d.dinnerTime,
                    enabled: d.dinnerEnabled,
                    onPicked: (t) => _update(d.copyWith(dinnerTime: t)),
                    onToggle: (v) => _update(d.copyWith(dinnerEnabled: v)),
                  ),
                  _divider(dividerColor),
                  _timeTile(
                    isDark: isDark,
                    icon: Icons.local_cafe_rounded,
                    iconColor: Colors.brown.shade300,
                    label: 'Post Dinner',
                    sub: 'Late snack or tea log',
                    time: d.postDinnerTime,
                    enabled: d.postDinnerEnabled,
                    onPicked: (t) => _update(d.copyWith(postDinnerTime: t)),
                    onToggle: (v) => _update(d.copyWith(postDinnerEnabled: v)),
                  ),
                ]),
              ),
              const SizedBox(height: 16),

              // ── Hydration (8) ──────────────────────────────────────────
              _sectionHeader(
                  '💧  Hydration',
                  '8 reminders · 250 ml each = 2 L/day',
                  const Color(0xFF26A69A),
                  enabled: d.hydrationEnabled,
                  onToggle: (on) => _update(d.copyWith(
                    hydrationEnabled: on,
                    hydration1Enabled: on,
                    hydration2Enabled: on,
                    hydration3Enabled: on,
                    hydration4Enabled: on,
                    hydration5Enabled: on,
                    hydration6Enabled: on,
                    hydration7Enabled: on,
                    hydration8Enabled: on,
                  ))),
              _card(
                cardBg: cardBg,
                leftColor: const Color(0xFF26A69A),
                child: Column(children: [
                  for (int i = 0; i < 8; i++) ...[
                    if (i > 0) _divider(dividerColor),
                    _hydrationTile(d, i, isDark),
                  ],
                ]),
              ),
              const SizedBox(height: 24),

              // Save button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    _saving ? 'Saving…' : 'Save & Apply Schedule',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // ── Today's Notification Status ────────────────────────────
              _sectionHeader(
                  '📋  Today\'s Status', 'live slot tracker', _green),
              FutureBuilder<Map<String, dynamic>>(
                future: _statusFuture,
                builder: (ctx, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: Padding(
                            padding: EdgeInsets.all(16),
                            child: CircularProgressIndicator()));
                  }
                  if (snap.hasError) {
                    return _card(
                      cardBg: cardBg,
                      leftColor: Colors.red,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          '⚠️ Status error: ${snap.error}',
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    );
                  }
                  final states =
                      (snap.data?['states'] as List?) ?? [];
                  if (states.isEmpty) {
                    return _card(
                      cardBg: cardBg,
                      leftColor: Colors.grey.shade300,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'No slots yet. Save the schedule above to queue today\'s 16 notification slots.',
                          style: TextStyle(
                              color: Colors.grey.shade600, height: 1.5),
                        ),
                      ),
                    );
                  }
                  final filtered = states.where((s) {
                    final type = s['notification_type'] as String? ?? '';
                    final important = ['wake', 'bedtime', 'breakfast', 'lunch', 'dinner'];
                    // Prioritize important ones OR anything already resolved
                    return important.contains(type) || s['status'] == 'resolved';
                  }).toList();

                  if (filtered.isEmpty && states.isNotEmpty) {
                    // Fallback to all if filter is too aggressive
                    filtered.addAll(List<Map<String, dynamic>>.from(states));
                  }

                  return _card(
                    cardBg: cardBg,
                    leftColor: _green,
                    child: Column(
                      children: filtered.asMap().entries.map((e) {
                        final isLast = e.key == filtered.length - 1;
                        return Column(children: [
                          _slotStatusTile(
                              e.value as Map<String, dynamic>, isDark),
                          if (!isLast) _divider(dividerColor),
                        ]);
                      }).toList(),
                    ),
                  );
                },
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _loadStatus,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Refresh'),
                  style: TextButton.styleFrom(foregroundColor: _green),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  // ── Widgets ──────────────────────────────────────────────────────────────

  Widget _infoBanner(bool isDark) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? _green.withOpacity(0.1) : _green.withOpacity(0.05),
          gradient: LinearGradient(colors: [
            _green.withOpacity(isDark ? 0.15 : 0.12),
            _green2.withOpacity(isDark ? 0.08 : 0.06),
          ]),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _green.withOpacity(isDark ? 0.3 : 0.2)),
        ),
        child: Row(children: [
          Icon(Icons.notifications_active_outlined,
              color: isDark ? _green2 : _green, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '16 daily micro-log reminders — 2 sleep · 6 nutrition · 8 hydration.\n'
              'Yes → logged instantly.  Need 15 min / 30 min → snoozes & resends.',
              style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  color: isDark ? const Color(0xFFA5D6A7) : const Color(0xFF2E7D32),
                  height: 1.5),
            ),
          ),
        ]),
      );

  Widget _sectionHeader(String title, String sub, Color color,
          {bool enabled = true, ValueChanged<bool>? onToggle}) =>
      Padding(
        padding: const EdgeInsets.only(left: 2, bottom: 8, top: 4),
        child: Row(children: [
          Container(
              width: 4,
              height: 20,
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: color)),
                Text(sub,
                    style: GoogleFonts.poppins(
                        fontSize: 11, color: Colors.grey.shade600)),
              ],
            ),
          ),
          if (onToggle != null)
            Transform.scale(
              scale: 0.7,
              child: Switch(
                value: enabled,
                onChanged: onToggle,
                activeColor: color,
              ),
            ),
        ]),
      );

  Widget _card({required Widget child, Color? leftColor, required Color cardBg}) => Container(
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: leftColor != null
              ? Border(left: BorderSide(color: leftColor, width: 4))
              : null,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4))
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: child,
        ),
      );

  Widget _divider(Color color) => Divider(height: 1, indent: 56, color: color);

  Widget _timeTile({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String sub,
    required String time,
    required void Function(String) onPicked,
    required bool isDark,
    bool enabled = true,
    required ValueChanged<bool> onToggle,
  }) =>
      ListTile(
        enabled: enabled,
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: (enabled ? iconColor : Colors.grey).withOpacity(0.12),
          child: Icon(icon, color: enabled ? iconColor : Colors.grey, size: 18),
        ),
        title: Text(label,
            style: GoogleFonts.poppins(
                fontSize: 13, 
                fontWeight: FontWeight.w600,
                color: enabled 
                    ? (isDark ? Colors.white.withOpacity(0.9) : Colors.black87)
                    : Colors.grey)),
        subtitle: Text(sub,
            style: GoogleFonts.poppins(
                fontSize: 11, color: isDark ? Colors.white54 : Colors.grey.shade500)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: enabled ? () => _pickTime(time, onPicked) : null,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: (enabled ? (isDark ? _green2 : _green) : Colors.grey).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(time,
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        color: enabled ? (isDark ? _green2 : _green) : Colors.grey,
                        fontSize: 13)),
              ),
            ),
            const SizedBox(width: 8),
            Transform.scale(
              scale: 0.7,
              child: Switch(
                value: enabled,
                onChanged: onToggle,
                activeColor: isDark ? _green2 : _green,
              ),
            ),
          ],
        ),
      );

  Widget _hydrationTile(NotificationPrefs d, int i, bool isDark) {
    final t = d.hydrationTimes[i];
    final enabledFlags = [
      d.hydration1Enabled, d.hydration2Enabled, d.hydration3Enabled, d.hydration4Enabled,
      d.hydration5Enabled, d.hydration6Enabled, d.hydration7Enabled, d.hydration8Enabled,
    ];
    final enabled = enabledFlags[i];
    final hydrColor = const Color(0xFF26A69A);
    return ListTile(
      enabled: enabled,
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: (enabled ? hydrColor : Colors.grey).withOpacity(0.12),
        child: Text('${i + 1}',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: enabled ? hydrColor : Colors.grey)),
      ),
      title: Text('Hydration ${i + 1}',
          style: GoogleFonts.poppins(
              fontSize: 13, 
              fontWeight: FontWeight.w600,
              color: enabled 
                  ? (isDark ? Colors.white.withOpacity(0.9) : Colors.black87)
                  : Colors.grey)),
      subtitle: Text('250 ml · tap Yes to log',
          style: GoogleFonts.poppins(
              fontSize: 11, color: isDark ? Colors.white54 : Colors.grey.shade500)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: enabled ? () => _pickTime(t, (picked) {
              _update(d.copyWith(
                hydration1Time: i == 0 ? picked : null,
                hydration2Time: i == 1 ? picked : null,
                hydration3Time: i == 2 ? picked : null,
                hydration4Time: i == 3 ? picked : null,
                hydration5Time: i == 4 ? picked : null,
                hydration6Time: i == 5 ? picked : null,
                hydration7Time: i == 6 ? picked : null,
                hydration8Time: i == 7 ? picked : null,
              ));
            }) : null,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: (enabled ? hydrColor : Colors.grey).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(t,
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      color: enabled ? hydrColor : Colors.grey,
                      fontSize: 13)),
            ),
          ),
          const SizedBox(width: 8),
          Transform.scale(
            scale: 0.7,
            child: Switch(
              value: enabled,
              onChanged: (v) {
                _update(d.copyWith(
                  hydration1Enabled: i == 0 ? v : null,
                  hydration2Enabled: i == 1 ? v : null,
                  hydration3Enabled: i == 2 ? v : null,
                  hydration4Enabled: i == 3 ? v : null,
                  hydration5Enabled: i == 4 ? v : null,
                  hydration6Enabled: i == 5 ? v : null,
                  hydration7Enabled: i == 6 ? v : null,
                  hydration8Enabled: i == 7 ? v : null,
                ));
              },
              activeColor: hydrColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _slotStatusTile(Map<String, dynamic> slot, bool isDark) {
    final status    = slot['status']            as String? ?? 'pending';
    final slotLabel = slot['slot_label']        as String? ?? '';
    final type      = slot['notification_type'] as String? ?? '';
    final action    = slot['action_taken']      as String?;
    final scheduled = slot['scheduled_utc']     as String?;

    const statusIcons = <String, IconData>{
      'pending':     Icons.schedule,
      'sent':        Icons.send,
      'reminded_15': Icons.notifications,
      'reminded_30': Icons.notifications_active,
      'resolved':    Icons.check_circle_rounded,
      'expired':     Icons.timer_off_outlined,
    };
    const statusColors = <String, Color>{
      'pending':     Color(0xFFFB8C00),
      'sent':        Color(0xFF1976D2),
      'reminded_15': Color(0xFF7B1FA2),
      'reminded_30': Color(0xFF6A1B9A),
      'resolved':    Color(0xFF2E7D32),
      'expired':     Color(0xFF9E9E9E),
    };
    const typeEmoji = <String, String>{
      'wake':            '☀️',
      'bedtime':         '🌙',
      'breakfast':       '🍳',
      'mid_morning':     '🍎',
      'lunch':           '🥗',
      'afternoon_break': '🍪',
      'dinner':          '🍽️',
      'post_dinner':     '🍵',
      'hydration':       '💧',
    };
    const typeLabel = <String, String>{
      'wake':            'Wake Up',
      'bedtime':         'Bedtime',
      'breakfast':       'Breakfast',
      'mid_morning':     'Mid Morning',
      'lunch':           'Lunch',
      'afternoon_break': 'Afternoon Break',
      'dinner':          'Dinner',
      'post_dinner':     'Post Dinner',
      'hydration':       'Hydration',
    };

    final icon  = statusIcons[status]  ?? Icons.circle_outlined;
    final color = statusColors[status] ?? const Color(0xFF9E9E9E);
    final emoji = typeEmoji[type]      ?? '📋';
    final tLbl  = typeLabel[type]      ?? type;

    String schedStr = '';
    if (scheduled != null && scheduled.length >= 16) {
      try {
        final dt = DateTime.parse(scheduled).toLocal();
        schedStr =
            '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      } catch (_) {}
    }

    final isRecorded = status == 'resolved';

    return ListTile(
      dense: true,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 16),
      ),
      title: Text('$emoji  $tLbl · $slotLabel',
          style: GoogleFonts.poppins(
              fontSize: 12, 
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white.withOpacity(0.9) : Colors.black87)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (schedStr.isNotEmpty)
                Text('⏰ $schedStr',
                    style: GoogleFonts.poppins(
                        fontSize: 10, color: isDark ? Colors.white38 : Colors.grey.shade500)),
              if (action != null) ...[
                const SizedBox(width: 8),
                Text('•  Action: ${action.toUpperCase()}',
                    style: GoogleFonts.poppins(
                        fontSize: 10, 
                        fontWeight: FontWeight.w700,
                        color: isRecorded ? _green2 : (isDark ? Colors.white38 : Colors.grey.shade500))),
              ],
            ],
          ),
        ],
      ),
      trailing: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(8),
          border: isRecorded ? Border.all(color: color.withOpacity(0.3)) : null,
        ),
        child: Text(isRecorded ? 'RECORDED' : status.toUpperCase(),
            style: GoogleFonts.poppins(
                fontSize: 9, 
                letterSpacing: 0.5,
                fontWeight: FontWeight.w800, 
                color: color)),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Toggle tile
// ─────────────────────────────────────────────────────────────────────────────
class _ToggleTile extends StatelessWidget {
  const _ToggleTile({
    required this.label,
    required this.icon,
    required this.value,
    required this.iconBg,
    required this.textColor,
    required this.secondaryColor,
    this.onToggle,
  });

  final String label;
  final IconData icon;
  final bool value;
  final Color iconBg, textColor, secondaryColor;
  final ValueChanged<bool>? onToggle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: iconBg, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: const Color(0xFF2E7D32), size: 20),
      ),
      title: Text(label,
          style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: textColor)),
      trailing: Switch(
        value: value,
        onChanged: onToggle,
        activeColor: const Color(0xFF2E7D32),
        activeTrackColor: const Color(0xFF2E7D32).withOpacity(0.25),
      ),
    );
  }
}
