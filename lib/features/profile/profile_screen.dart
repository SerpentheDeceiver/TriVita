import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/theme_provider.dart';
import '../../providers/auth_provider.dart';
import '../notifications/notification_preferences_page.dart';
import '../../providers/notification_prefs_provider.dart';
import '../onboarding/onboarding_screen.dart';

// ── Palette ───────────────────────────────────────────────────────────────────
const _green   = Color(0xFF2E7D32);
const _green2  = Color(0xFF43A047);
const _greenBg = Color(0xFFE8F5E9);

// ─────────────────────────────────────────────────────────────────────────────
// ProfileScreen
// ─────────────────────────────────────────────────────────────────────────────
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = ref.watch(themeProvider);
    final isD        = Theme.of(context).brightness == Brightness.dark;

    final textPri   = isD ? const Color(0xFFE8F5E9) : const Color(0xFF1B3A1E);
    final textSec   = isD ? const Color(0xFF8EAD91) : const Color(0xFF546A5A);
    final cardColor = isD ? const Color(0xFF1E3320) : Colors.white;
    final iconBg    = isD ? const Color(0xFF243B26) : _greenBg;
    final divLine   = isD ? const Color(0xFF2A4A2D) : const Color(0xFFDCECDE);

    return Scaffold(
      backgroundColor:
          isD ? const Color(0xFF0D1B0E) : const Color(0xFFF1F8F4),
      appBar: AppBar(
        title: Text(
          'Profile',
          style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600, fontSize: 18, color: textPri),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
        child: Column(
          children: [
            // ── Profile header ──────────────────────────────────
            _ProfileHeader(isD: isD, textPri: textPri, textSec: textSec),
            const SizedBox(height: 22),

            // ── Notifications ───────────────────────────────────
            _SettingsCard(
              title: 'Notifications',
              cardColor: cardColor,
              textPri: textPri,
              divLine: divLine,
              children: [
                _ActionTile(
                  label: 'Notification Schedule',
                  icon: Icons.notifications_active_outlined,
                  iconBg: iconBg,
                  textColor: textPri,
                  secondaryColor: textSec,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const NotificationPreferencesPage())),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // ── Preferences ─────────────────────────────────────
            _SettingsCard(
              title: 'Preferences',
              cardColor: cardColor,
              textPri: textPri,
              divLine: divLine,
              children: [
                _ToggleTile(
                  label: 'Dark Mode',
                  icon: Icons.dark_mode_outlined,
                  value: isDarkMode,
                  iconBg: iconBg,
                  textColor: textPri,
                  secondaryColor: textSec,
                  onToggle: (v) {
                    final prefsAsync = ref.read(notificationPrefsProvider);
                    prefsAsync.whenData((p) {
                      ref.read(notificationPrefsProvider.notifier).save(
                        p.copyWith(darkMode: v)
                      );
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),


            // ── Sign out button ──────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () async {
                  try {
                    final authService = ref.read(authServiceProvider);
                    await authService.signOut();
                    if (context.mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                            builder: (_) => const OnboardingScreen()),
                        (route) => false,
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(e.toString()),
                          backgroundColor: Colors.red));
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade50,
                  foregroundColor: Colors.red.shade700,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: Text('Sign Out',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600, fontSize: 14)),
              ),
            ),
            const SizedBox(height: 24),

            // ── Version badge ────────────────────────────────────
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: _green.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _green.withOpacity(0.20)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                      color: Color(0xFF22C55E), shape: BoxShape.circle),
                ),
                const SizedBox(width: 7),
                Text('TriVita AI v2.1',
                    style: GoogleFonts.poppins(
                        color: _green,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Profile header — green gradient card with stats
// ─────────────────────────────────────────────────────────────────────────────
class _ProfileHeader extends ConsumerWidget {
  const _ProfileHeader(
      {required this.isD, required this.textPri, required this.textSec});
  final bool isD;
  final Color textPri, textSec;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user        = ref.watch(currentUserProvider);
    final displayName = user?.displayName ?? 'User';
    final email       = user?.email ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_green, _green2],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: _green.withOpacity(0.25),
              blurRadius: 20,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        children: [
          Row(children: [
            Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 3))
                ],
              ),
              child: const Icon(Icons.person_rounded, size: 36, color: _green),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(displayName,
                        style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
                    if (email.isNotEmpty)
                      Text(email,
                          style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.white.withOpacity(0.80))),
                  ]),
            ),
          ]),
          const SizedBox(height: 16),
          // Stats row
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            _StatChip(label: 'Sleep', value: '7.2h'),
            _VertDivider(),
            _StatChip(label: 'Water', value: '2.1L'),
            _VertDivider(),
            _StatChip(label: 'Streak', value: '14d'),
          ]),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value,
            style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white)),
        Text(label,
            style: GoogleFonts.poppins(
                fontSize: 10, color: Colors.white.withOpacity(0.80))),
      ]);
}

class _VertDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
      width: 1, height: 30, color: Colors.white.withOpacity(0.30));
}

// ─────────────────────────────────────────────────────────────────────────────
// Settings card — white surface with green left-border accent
// ─────────────────────────────────────────────────────────────────────────────
class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.title,
    required this.children,
    required this.cardColor,
    required this.textPri,
    required this.divLine,
  });

  final String title;
  final List<Widget> children;
  final Color cardColor, textPri, divLine;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border(left: BorderSide(color: _green, width: 3)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 14,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text(title,
                style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _green,
                    letterSpacing: 0.3)),
          ),
          Divider(height: 1, color: divLine, indent: 16, endIndent: 16),
          ...children,
        ],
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
        child: Icon(icon, color: _green, size: 20),
      ),
      title: Text(label,
          style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: textColor)),
      trailing: Switch(
        value: value,
        onChanged: onToggle,
        activeColor: _green,
        activeTrackColor: _green.withOpacity(0.25),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Action tile
// ─────────────────────────────────────────────────────────────────────────────
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.label,
    required this.icon,
    required this.iconBg,
    required this.textColor,
    required this.secondaryColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color iconBg, textColor, secondaryColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: iconBg, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: _green, size: 20),
      ),
      title: Text(label,
          style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: textColor)),
      trailing:
          Icon(Icons.chevron_right_rounded, color: secondaryColor, size: 20),
      onTap: onTap,
    );
  }
}
