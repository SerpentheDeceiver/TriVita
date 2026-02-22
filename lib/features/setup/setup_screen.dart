import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../navigation/main_navigation.dart';
import '../../providers/user_provider.dart';

class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _nameController = TextEditingController();
  int _age = 25;
  String _gender = 'male';
  double _weight = 70;
  double _height = 170;
  String _weightGoal = 'maintain';
  double _targetWeightChange = 0;
  int _targetTimeline = 12;
  String _activityLevel = 'moderate';
  String _lifestyle = 'moderate';
  String _sleepTime = '10:00 PM';
  String _wakeTime = '6:00 AM';
  bool _isLoading = false;

  // Long-press age repeat
  Timer? _ageTimer;
  int _ageRepeatCount = 0;

  void _startAgeRepeat(int delta) {
    _ageRepeatCount = 0;
    _applyAgeDelta(delta);
    _ageTimer = Timer.periodic(
      Duration(milliseconds: _ageRepeatCount < 8 ? 180 : 80),
      (t) {
        _ageRepeatCount++;
        _applyAgeDelta(delta);
        // Restart timer with faster interval after a few ticks
        if (_ageRepeatCount == 8) {
          _stopAgeRepeat();
          _startAgeRepeatFast(delta);
        }
      },
    );
  }

  void _startAgeRepeatFast(int delta) {
    _ageTimer = Timer.periodic(const Duration(milliseconds: 60), (_) {
      _applyAgeDelta(delta);
    });
  }

  void _stopAgeRepeat() {
    _ageTimer?.cancel();
    _ageTimer = null;
  }

  void _applyAgeDelta(int delta) {
    setState(() => _age = (_age + delta).clamp(10, 100));
  }

  /// National Sleep Foundation age-based recommendation.
  static double _computeSleepGoal(int age) {
    if (age <= 13) return 10.0;
    if (age <= 17) return 9.0;
    if (age <= 64) return 8.0;
    return 7.5;
  }

  @override
  void initState() {
    super.initState();
    // Pre-fill name and email from Firebase
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _nameController.text = user.displayName ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageTimer?.cancel();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty) {
      _showError('Please enter your name');
      return;
    }

    setState(() => _isLoading = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showError('User not authenticated');
      setState(() => _isLoading = false);
      return;
    }

    try {
      final success = await ref.read(userProfileProvider.notifier).createUser(
        userId: user.uid,
        name: _nameController.text.trim(),
        email: user.email ?? '',
        age: _age,
        weight: _weight,
        height: _height,
        gender: _gender,
        weightGoal: _weightGoal,
        targetWeightChangeKg: _targetWeightChange,
        targetTimelineWeeks: _targetTimeline,
        activityLevel: _activityLevel,
        sleepTargetHours: _computeSleepGoal(_age),
        sleepTime: _sleepTime,
        wakeTime: _wakeTime,
        lifestyle: _lifestyle,
      );

      if (!mounted) return;

      if (success) {
        // Navigate to main app
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MainNavigation()),
        );
      } else {
        _showError('Failed to create profile. Please try again.');
      }
    } catch (e) {
      if (mounted) {
        _showError('Error: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Text(
                'Let\'s personalize\nyour experience',
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1E293B),
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tell us about yourself to get personalized health insights',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 32),
              
              // Name
              _buildCard(
                title: 'Name',
                child: TextField(
                  controller: _nameController,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: 'Enter your name',
                    hintStyle: TextStyle(color: Colors.grey.shade400),
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Age
              _buildCard(
                title: 'Age',
                child: Row(
                  children: [
                    // Minus
                    GestureDetector(
                      onTap: () => setState(() => _age = (_age - 1).clamp(10, 100)),
                      onLongPress: () => _startAgeRepeat(-1),
                      onLongPressUp: _stopAgeRepeat,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0EA5A4).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.remove_rounded,
                            color: Color(0xFF0EA5A4), size: 22),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '$_age years',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ),
                    // Plus
                    GestureDetector(
                      onTap: () => setState(() => _age = (_age + 1).clamp(10, 100)),
                      onLongPress: () => _startAgeRepeat(1),
                      onLongPressUp: _stopAgeRepeat,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0EA5A4).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.add_rounded,
                            color: Color(0xFF0EA5A4), size: 22),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              
              // Gender
              _buildCard(
                title: 'Gender',
                child: Row(
                  children: ['male', 'female', 'other'].map((gender) {
                    final isSelected = _gender == gender;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: GestureDetector(
                          onTap: () => setState(() => _gender = gender),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF0EA5A4) : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              gender[0].toUpperCase() + gender.substring(1),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.grey.shade600,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),
              
              // Height
              _buildCard(
                title: 'Height (cm)',
                child: Column(
                  children: [
                    Slider(
                      value: _height,
                      min: 140,
                      max: 220,
                      divisions: 80,
                      activeColor: const Color(0xFF0EA5A4),
                      label: _height.toStringAsFixed(0),
                      onChanged: (value) => setState(() => _height = value),
                    ),
                    Text(
                      '${_height.toStringAsFixed(0)} cm',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              
              // Weight
              _buildCard(
                title: 'Weight (kg)',
                child: Column(
                  children: [
                    Slider(
                      value: _weight,
                      min: 40,
                      max: 150,
                      divisions: 110,
                      activeColor: const Color(0xFF0EA5A4),
                      label: _weight.toStringAsFixed(1),
                      onChanged: (value) => setState(() => _weight = value),
                    ),
                    Text(
                      '${_weight.toStringAsFixed(1)} kg',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              
              // Weight Goal
              _buildCard(
                title: 'Weight Goal',
                child: Row(
                  children: ['reduce', 'maintain', 'increase'].map((goal) {
                    final isSelected = _weightGoal == goal;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: GestureDetector(
                          onTap: () => setState(() => _weightGoal = goal),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF0EA5A4) : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              goal[0].toUpperCase() + goal.substring(1),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.grey.shade600,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              // Conditional: target weight change + timeline
              if (_weightGoal == 'increase' || _weightGoal == 'reduce') ...([
                _buildCard(
                  title: _weightGoal == 'increase'
                      ? 'Target Weight to Gain (kg)'
                      : 'Target Weight to Lose (kg)',
                  child: Column(
                    children: [
                      Slider(
                        value: _targetWeightChange,
                        min: 0,
                        max: 30,
                        divisions: 60,
                        activeColor: _weightGoal == 'increase'
                            ? const Color(0xFF10B981)
                            : const Color(0xFFEF4444),
                        label: '${_targetWeightChange.toStringAsFixed(1)} kg',
                        onChanged: (v) =>
                            setState(() => _targetWeightChange = v),
                      ),
                      Text(
                        '${_targetWeightChange.toStringAsFixed(1)} kg',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _buildCard(
                  title: 'Timeline (weeks)',
                  child: Column(
                    children: [
                      Slider(
                        value: _targetTimeline.toDouble(),
                        min: 1,
                        max: 52,
                        divisions: 51,
                        activeColor: const Color(0xFF0EA5A4),
                        label: '$_targetTimeline weeks',
                        onChanged: (v) =>
                            setState(() => _targetTimeline = v.round()),
                      ),
                      Text(
                        '$_targetTimeline weeks',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ]),

              // Activity Level
              _buildCard(
                title: 'Activity Level',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    {'val': 'sedentary', 'label': 'Sedentary'},
                    {'val': 'light', 'label': 'Light'},
                    {'val': 'moderate', 'label': 'Moderate'},
                    {'val': 'active', 'label': 'Active'},
                    {'val': 'very_active', 'label': 'Very Active'},
                  ].map((activity) {
                    final isSelected = _activityLevel == activity['val'];
                    return GestureDetector(
                      onTap: () => setState(() => _activityLevel = activity['val']!),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF0EA5A4) : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          activity['label']!,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              // Sleep goal info (auto-computed from age — not user-editable)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: const Color(0xFF8B5CF6).withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.nightlight_round,
                        color: Color(0xFF8B5CF6), size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Recommended Sleep Goal',
                            style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1E293B)),
                          ),
                          Text(
                            'Based on your age ($_age): '  
                            '${_computeSleepGoal(_age).toStringAsFixed(1)} hrs/night',
                            style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: const Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${_computeSleepGoal(_age).toStringAsFixed(1)} hrs',
                      style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF8B5CF6)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Sleep Schedule
              _buildCard(
                title: 'Sleep Schedule',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Sleep Time ──
                    Row(
                      children: [
                        const Icon(Icons.bedtime_rounded,
                            color: Color(0xFF8B5CF6), size: 20),
                        const SizedBox(width: 8),
                        Text('Sleep Time',
                            style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ['9:00 PM', '10:00 PM', '11:00 PM', '12:00 AM'].map((t) {
                        final sel = _sleepTime == t;
                        return GestureDetector(
                          onTap: () => setState(() => _sleepTime = t),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 9),
                            decoration: BoxDecoration(
                              color: sel
                                  ? const Color(0xFF8B5CF6)
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(t,
                                style: TextStyle(
                                    fontSize: 13,
                                    color: sel
                                        ? Colors.white
                                        : Colors.grey.shade600,
                                    fontWeight: FontWeight.w600)),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    // ── Wake Time ──
                    Row(
                      children: [
                        const Icon(Icons.wb_sunny_rounded,
                            color: Color(0xFFF59E0B), size: 20),
                        const SizedBox(width: 8),
                        Text('Wake Time',
                            style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ['5:00 AM', '6:00 AM', '7:00 AM', '8:00 AM']
                          .map((t) {
                        final sel = _wakeTime == t;
                        return GestureDetector(
                          onTap: () => setState(() => _wakeTime = t),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 9),
                            decoration: BoxDecoration(
                              color: sel
                                  ? const Color(0xFFF59E0B)
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(t,
                                style: TextStyle(
                                    fontSize: 13,
                                    color: sel
                                        ? Colors.white
                                        : Colors.grey.shade600,
                                    fontWeight: FontWeight.w600)),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              
              // Save Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0EA5A4),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                    disabledBackgroundColor: Colors.grey.shade300,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Continue to Dashboard',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                        ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
