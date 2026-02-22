import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/meal_plan_provider.dart';
import '../../providers/user_provider.dart';

class MealPlannerPage extends ConsumerStatefulWidget {
  const MealPlannerPage({super.key});

  @override
  ConsumerState<MealPlannerPage> createState() => _MealPlannerPageState();
}

class _MealPlannerPageState extends ConsumerState<MealPlannerPage> {
  static const int _slotCount = 6;
  static const _slotOrder = [
    'breakfast', 'mid_morning', 'lunch', 'afternoon_break', 'dinner', 'post_dinner'
  ];
  static const _slotLabels = {
    'breakfast':       'Breakfast',
    'mid_morning':     'Mid Morning',
    'lunch':           'Lunch',
    'afternoon_break': 'Afternoon Break',
    'dinner':          'Dinner',
    'post_dinner':     'Post Dinner',
  };
  static const _slotTimes = {
    'breakfast':       '8:00 AM',
    'mid_morning':     '10:30 AM',
    'lunch':           '1:00 PM',
    'afternoon_break': '4:00 PM',
    'dinner':          '7:30 PM',
    'post_dinner':     '9:00 PM',
  };
  static const _slotIcons = {
    'breakfast':       Icons.free_breakfast_rounded,
    'mid_morning':     Icons.apple_rounded,
    'lunch':           Icons.lunch_dining_rounded,
    'afternoon_break': Icons.cookie_rounded,
    'dinner':          Icons.dinner_dining_rounded,
    'post_dinner':     Icons.local_cafe_rounded,
  };

  // TextEditingControllers for edit mode
  late final List<TextEditingController> _nameCtrl =
      List.generate(_slotCount, (_) => TextEditingController());
  late final List<TextEditingController> _descCtrl =
      List.generate(_slotCount, (_) => TextEditingController());
  late final List<TextEditingController> _calCtrl =
      List.generate(_slotCount, (_) => TextEditingController(text: '0'));
  late final List<TextEditingController> _protCtrl =
      List.generate(_slotCount, (_) => TextEditingController(text: '0'));
  late final List<TextEditingController> _carbCtrl =
      List.generate(_slotCount, (_) => TextEditingController(text: '0'));
  late final List<TextEditingController> _fatCtrl =
      List.generate(_slotCount, (_) => TextEditingController(text: '0'));

  bool _controllersPopulated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final today = DateTime.now().toIso8601String().substring(0, 10);
      ref.read(mealPlanProvider.notifier).fetchPlan(today);
    });
  }

  @override
  void dispose() {
    for (final c in [
      ..._nameCtrl, ..._descCtrl, ..._calCtrl, ..._protCtrl, ..._carbCtrl, ..._fatCtrl
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _populateControllers(List<Map<String, dynamic>> meals) {
    final bySlot = {for (final m in meals) m['meal_type'] as String: m};
    for (int i = 0; i < _slotCount; i++) {
      final m = bySlot[_slotOrder[i]] ?? {};
      _nameCtrl[i].text = (m['meal_name']  as String? ?? '');
      _descCtrl[i].text = (m['description'] as String? ?? '');
      _calCtrl[i].text  = (m['calories']    as num?)?.toInt().toString() ?? '0';
      _protCtrl[i].text = (m['protein_g']   as num?)?.toInt().toString() ?? '0';
      _carbCtrl[i].text = (m['carbs_g']     as num?)?.toInt().toString() ?? '0';
      _fatCtrl[i].text  = (m['fat_g']       as num?)?.toInt().toString() ?? '0';
    }
    _controllersPopulated = true;
  }

  List<Map<String, dynamic>> _buildMealsFromControllers() {
    return List.generate(_slotCount, (i) => {
      'meal_type':   _slotOrder[i],
      'meal_name':   _nameCtrl[i].text.trim(),
      'description': _descCtrl[i].text.trim(),
      'calories':    int.tryParse(_calCtrl[i].text)  ?? 0,
      'protein_g':   int.tryParse(_protCtrl[i].text) ?? 0,
      'carbs_g':     int.tryParse(_carbCtrl[i].text) ?? 0,
      'fat_g':       int.tryParse(_fatCtrl[i].text)  ?? 0,
    });
  }

  String _dayLabel(DateTime d, int offset) {
    if (offset == 0) return 'Today';
    if (offset == 1) return 'Tomorrow';
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${weekdays[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}';
  }

  List<Map<String, String>> _buildDayChoices() {
    final today = DateTime.now();
    return List.generate(7, (i) {
      final d = today.add(Duration(days: i));
      return {
        'date':  d.toIso8601String().substring(0, 10),
        'label': _dayLabel(d, i),
      };
    });
  }

  Future<void> _showCuisinePicker() async {
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _CuisinePicker(
        onSelected: (cuisine) async {
          Navigator.pop(context);
          await ref.read(mealPlanProvider.notifier).generateAi(cuisine);
          final meals = ref.read(mealPlanProvider).editingMeals;
          if (meals.isNotEmpty && mounted) {
            setState(() => _populateControllers(meals));
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mps     = ref.watch(mealPlanProvider);
    final profile = ref.watch(userProfileProvider);
    final targets = profile?.targets;
    final calorieTarget = targets?.calorieTarget ?? 2000;
    final proteinTarget = targets?.proteinTargetG ?? 112;
    final carbsTarget   =
        ((calorieTarget - proteinTarget * 4 - calorieTarget * 0.25) / 4)
            .round()
            .clamp(0, 9999)
            .toInt();

    // Sync controllers when AI populates editingMeals
    if (mps.isEditing && mps.editingMeals.isNotEmpty && !_controllersPopulated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _populateControllers(mps.editingMeals));
      });
    }
    if (!mps.isEditing) _controllersPopulated = false;

    final days = _buildDayChoices();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Meal Planner',
            style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E293B))),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── 1. Nutrition Targets Card ────────────────────────────────
            _TargetsCard(
              calorieTarget: calorieTarget,
              proteinTarget: proteinTarget,
              carbsTarget: carbsTarget,
            ),
            const SizedBox(height: 20),

            // ─── 2. AI Suggestion Strip ───────────────────────────────────
            if (mps.hasPlan &&
                (mps.plan?['daily_summary'] as String? ?? '').isNotEmpty)
              _SuggestionStrip(summary: mps.plan!['daily_summary'] as String),
            if (mps.hasPlan &&
                (mps.plan?['daily_summary'] as String? ?? '').isNotEmpty)
              const SizedBox(height: 20),

            // ─── 3. Day selector + Meal Card ──────────────────────────────
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 16,
                      offset: const Offset(0, 4))
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with day dropdown
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 12, 0),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_month_rounded,
                            color: Color(0xFFEF4444), size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text("Today's Meal",
                              style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF1E293B))),
                        ),
                        DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: mps.selectedDate,
                            icon: const Icon(Icons.keyboard_arrow_down_rounded,
                                color: Color(0xFF64748B)),
                            style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: const Color(0xFF1E293B),
                                fontWeight: FontWeight.w500),
                            items: days
                                .map((d) => DropdownMenuItem(
                                      value: d['date'],
                                      child: Text(d['label']!,
                                          style: GoogleFonts.poppins(fontSize: 13)),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                ref
                                    .read(mealPlanProvider.notifier)
                                    .selectDate(val);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 24, indent: 20, endIndent: 20),

                  // Body
                  if (mps.isLoading)
                    const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(
                          child: CircularProgressIndicator(
                              color: Color(0xFFEF4444))),
                    )
                  else if (mps.isEditing)
                    _buildEditBody(mps)
                  else if (mps.hasPlan)
                    _buildViewBody(mps)
                  else
                    _buildEmptyBody(mps),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Empty state
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildEmptyBody(MealPlanState mps) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      child: Column(
        children: [
          const Icon(Icons.restaurant_menu_rounded,
              color: Color(0xFFCBD5E1), size: 64),
          const SizedBox(height: 12),
          Text('No meal plan for this day',
              style: GoogleFonts.poppins(
                  fontSize: 15,
                  color: const Color(0xFF94A3B8),
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          Text(
            'Create a personalised plan or let AI generate one for you.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
                fontSize: 13, color: const Color(0xFFCBD5E1)),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () =>
                  ref.read(mealPlanProvider.notifier).startEdit(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text('Add Meal Plan',
                  style: GoogleFonts.poppins(
                      fontSize: 14, fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ),
          if (mps.error != null) ...[
            const SizedBox(height: 12),
            Text('Error: ${mps.error}',
                style: GoogleFonts.poppins(
                    fontSize: 12, color: Colors.red)),
          ],
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // View saved plan
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildViewBody(MealPlanState mps) {
    final meals = List<Map<String, dynamic>>.from(
        (mps.plan?['meals'] as List<dynamic>? ?? [])
            .map((m) => Map<String, dynamic>.from(m as Map)));
    final bySlot = {for (final m in meals) m['meal_type'] as String: m};
    final cuisineType =
        mps.plan?['cuisine_type'] as String? ?? 'international';
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _CuisineBadge(cuisineType: cuisineType),
          ),
          const SizedBox(height: 12),
          ...List.generate(_slotCount, (i) {
            final slot = _slotOrder[i];
            return _MealViewTile(
              label: _slotLabels[slot]!,
              time:  _slotTimes[slot]!,
              icon:  _slotIcons[slot]!,
              meal:  bySlot[slot],
            );
          }),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  setState(() => _controllersPopulated = false);
                  ref.read(mealPlanProvider.notifier).startEdit();
                },
                icon: const Icon(Icons.edit_rounded, size: 16),
                label: Text('Edit Plan',
                    style: GoogleFonts.poppins(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFEF4444),
                  side:
                      const BorderSide(color: Color(0xFFEF4444), width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Edit mode
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildEditBody(MealPlanState mps) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (mps.isGenerating)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(color: Color(0xFFEF4444)),
                    SizedBox(height: 12),
                    Text('AI is crafting your meal plan...',
                        style: TextStyle(color: Color(0xFF94A3B8))),
                  ],
                ),
              ),
            )
          else ...[
            if ((mps.aiSummary ?? '').isNotEmpty) ...[
              _SuggestionStrip(summary: mps.aiSummary!),
              const SizedBox(height: 14),
            ],
            // 6 editable meal rows
            ...List.generate(
                _slotCount,
                (i) => _MealEditTile(
                      label:    _slotLabels[_slotOrder[i]]!,
                      time:     _slotTimes[_slotOrder[i]]!,
                      icon:     _slotIcons[_slotOrder[i]]!,
                      nameCtrl: _nameCtrl[i],
                      descCtrl: _descCtrl[i],
                      calCtrl:  _calCtrl[i],
                      protCtrl: _protCtrl[i],
                      carbCtrl: _carbCtrl[i],
                      fatCtrl:  _fatCtrl[i],
                    )),
            const SizedBox(height: 10),
            // Generate by AI
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _showCuisinePicker,
                icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                label: Text('Generate by AI',
                    style: GoogleFonts.poppins(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF8B5CF6),
                  side:
                      const BorderSide(color: Color(0xFF8B5CF6), width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Save
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final meals = _buildMealsFromControllers();
                  final notifier = ref.read(mealPlanProvider.notifier);
                  for (int i = 0; i < _slotCount; i++) {
                    notifier.updateEditingMeal(i, 'meal_type',   meals[i]['meal_type']);
                    notifier.updateEditingMeal(i, 'meal_name',   meals[i]['meal_name']);
                    notifier.updateEditingMeal(i, 'description', meals[i]['description']);
                    notifier.updateEditingMeal(i, 'calories',    meals[i]['calories']);
                    notifier.updateEditingMeal(i, 'protein_g',   meals[i]['protein_g']);
                    notifier.updateEditingMeal(i, 'carbs_g',     meals[i]['carbs_g']);
                    notifier.updateEditingMeal(i, 'fat_g',       meals[i]['fat_g']);
                  }
                  await notifier.savePlan();
                  setState(() => _controllersPopulated = false);
                },
                icon: const Icon(Icons.save_rounded, size: 16),
                label: Text('Save Plan',
                    style: GoogleFonts.poppins(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () {
                  ref.read(mealPlanProvider.notifier).cancelEdit();
                  setState(() => _controllersPopulated = false);
                },
                child: Text('Cancel',
                    style: GoogleFonts.poppins(
                        fontSize: 13, color: const Color(0xFF94A3B8))),
              ),
            ),
            if (mps.error != null)
              Text('Error: ${mps.error}',
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: Colors.red)),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _TargetsCard extends StatelessWidget {
  final int calorieTarget, proteinTarget, carbsTarget;
  const _TargetsCard(
      {required this.calorieTarget,
      required this.proteinTarget,
      required this.carbsTarget});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEF4444), Color(0xFFF97316)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFFEF4444).withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 8))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.track_changes_rounded,
                color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text('Nutrition Targets',
                style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
          ]),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                  child: _TargetChip(
                      label: 'Calories',
                      value: '$calorieTarget',
                      unit: 'kcal')),
              const SizedBox(width: 10),
              Expanded(
                  child: _TargetChip(
                      label: 'Protein',
                      value: '$proteinTarget',
                      unit: 'g')),
              const SizedBox(width: 10),
              Expanded(
                  child: _TargetChip(
                      label: 'Carbs', value: '$carbsTarget', unit: 'g')),
            ],
          ),
        ],
      ),
    );
  }
}

class _TargetChip extends StatelessWidget {
  final String label, value, unit;
  const _TargetChip(
      {required this.label, required this.value, required this.unit});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(value,
              style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
          Text(unit,
              style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: Colors.white.withValues(alpha: 0.8))),
          Text(label,
              style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: Colors.white.withValues(alpha: 0.8))),
        ],
      ),
    );
  }
}

class _SuggestionStrip extends StatelessWidget {
  final String summary;
  const _SuggestionStrip({required this.summary});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF86EFAC)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome_rounded,
              color: Color(0xFF16A34A), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(summary,
                style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: const Color(0xFF15803D),
                    height: 1.4)),
          ),
        ],
      ),
    );
  }
}

class _CuisineBadge extends StatelessWidget {
  final String cuisineType;
  const _CuisineBadge({required this.cuisineType});

  String get _label {
    switch (cuisineType) {
      case 'north_indian': return 'North Indian';
      case 'south_indian': return 'South Indian';
      default:             return 'International';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: const Color(0xFFFB923C).withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.restaurant_rounded,
              size: 12, color: Color(0xFFF97316)),
          const SizedBox(width: 4),
          Text(_label,
              style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: const Color(0xFFF97316),
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _MealViewTile extends StatelessWidget {
  final String label, time;
  final IconData icon;
  final Map<String, dynamic>? meal;
  const _MealViewTile(
      {required this.label,
      required this.time,
      required this.icon,
      this.meal});

  @override
  Widget build(BuildContext context) {
    final name = meal?['meal_name']  as String? ?? '--';
    final desc = meal?['description'] as String? ?? '';
    final cal  = (meal?['calories']   as num?)?.toInt() ?? 0;
    final prot = (meal?['protein_g']  as num?)?.toInt() ?? 0;
    final carb = (meal?['carbs_g']    as num?)?.toInt() ?? 0;
    final fat  = (meal?['fat_g']      as num?)?.toInt() ?? 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1F2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFFEF4444), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(label,
                      style: GoogleFonts.poppins(
                          fontSize: 12, color: const Color(0xFF94A3B8))),
                  const SizedBox(width: 6),
                  Text('· $time',
                      style: GoogleFonts.poppins(
                          fontSize: 11, color: const Color(0xFFCBD5E1))),
                ]),
                const SizedBox(height: 2),
                Text(name,
                    style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1E293B))),
                if (desc.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(desc,
                      style: GoogleFonts.poppins(
                          fontSize: 12, color: const Color(0xFF64748B))),
                ],
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _MacroPill('$cal kcal', const Color(0xFFEF4444)),
                    _MacroPill('P ${prot}g', const Color(0xFF3B82F6)),
                    _MacroPill('C ${carb}g', const Color(0xFF22C55E)),
                    _MacroPill('F ${fat}g',  const Color(0xFFF97316)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroPill extends StatelessWidget {
  final String text;
  final Color color;
  const _MacroPill(this.text, this.color);
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text,
          style: GoogleFonts.poppins(
              fontSize: 10, color: color, fontWeight: FontWeight.w600)),
    );
  }
}

class _MealEditTile extends StatelessWidget {
  final String label, time;
  final IconData icon;
  final TextEditingController nameCtrl, descCtrl, calCtrl, protCtrl, carbCtrl, fatCtrl;
  const _MealEditTile({
    required this.label, required this.time, required this.icon,
    required this.nameCtrl, required this.descCtrl,
    required this.calCtrl,  required this.protCtrl,
    required this.carbCtrl, required this.fatCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: const Color(0xFFEF4444), size: 18),
            const SizedBox(width: 8),
            Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1E293B))),
            const SizedBox(width: 6),
            Text('· $time',
                style: GoogleFonts.poppins(
                    fontSize: 11, color: const Color(0xFF94A3B8))),
          ]),
          const SizedBox(height: 10),
          _buildTextField(nameCtrl,
              hint: 'Meal name (e.g. Oatmeal with berries)', large: true),
          const SizedBox(height: 8),
          _buildTextField(descCtrl,
              hint: 'Description (optional)', large: false),
          const SizedBox(height: 8),
          Row(children: [
            _MacroField(label: 'Cal',    ctrl: calCtrl,  color: const Color(0xFFEF4444)),
            const SizedBox(width: 6),
            _MacroField(label: 'Prot(g)', ctrl: protCtrl, color: const Color(0xFF3B82F6)),
            const SizedBox(width: 6),
            _MacroField(label: 'Carb(g)', ctrl: carbCtrl, color: const Color(0xFF22C55E)),
            const SizedBox(width: 6),
            _MacroField(label: 'Fat(g)',  ctrl: fatCtrl,  color: const Color(0xFFF97316)),
          ]),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl,
      {required String hint, required bool large}) {
    return TextField(
      controller: ctrl,
      style: GoogleFonts.poppins(fontSize: large ? 13 : 12),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(
            fontSize: large ? 12 : 11, color: const Color(0xFFCBD5E1)),
        isDense: true,
        contentPadding:
            EdgeInsets.symmetric(horizontal: 12, vertical: large ? 10 : 8),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFEF4444))),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }
}

class _MacroField extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final Color color;
  const _MacroField(
      {required this.label, required this.ctrl, required this.color});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: TextField(
        controller: ctrl,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: GoogleFonts.poppins(
            fontSize: 12, color: color, fontWeight: FontWeight.w600),
        textAlign: TextAlign.center,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.poppins(fontSize: 10, color: color),
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:
                  BorderSide(color: color.withValues(alpha: 0.3))),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:
                  BorderSide(color: color.withValues(alpha: 0.3))),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: color)),
          filled: true,
          fillColor: color.withValues(alpha: 0.05),
        ),
      ),
    );
  }
}

class _CuisinePicker extends StatelessWidget {
  final void Function(String) onSelected;
  const _CuisinePicker({required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),
          Text('Choose Cuisine Style',
              style: GoogleFonts.poppins(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1E293B))),
          Text('AI will generate a full-day plan based on your choice.',
              style: GoogleFonts.poppins(
                  fontSize: 12, color: const Color(0xFF94A3B8))),
          const SizedBox(height: 20),
          _CuisineTile(
            label:    'International',
            icon:     Icons.public_rounded,
            subtitle: 'Western, Mediterranean & Asian fusion',
            value:    'international',
            onTap:    onSelected,
          ),
          const SizedBox(height: 10),
          _CuisineTile(
            label:    'North Indian',
            icon:     Icons.set_meal_rounded,
            subtitle: 'Roti, dal, paneer, sabzi & rice dishes',
            value:    'north_indian',
            onTap:    onSelected,
          ),
          const SizedBox(height: 10),
          _CuisineTile(
            label:    'South Indian',
            icon:     Icons.rice_bowl_rounded,
            subtitle: 'Idli, dosa, sambar, rice & chutneys',
            value:    'south_indian',
            onTap:    onSelected,
          ),
        ],
      ),
    );
  }
}

class _CuisineTile extends StatelessWidget {
  final String label, subtitle, value;
  final IconData icon;
  final void Function(String) onTap;
  const _CuisineTile(
      {required this.label,
      required this.icon,
      required this.subtitle,
      required this.value,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onTap(value),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEDED),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: const Color(0xFFEF4444), size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1E293B))),
                  Text(subtitle,
                      style: GoogleFonts.poppins(
                          fontSize: 12, color: const Color(0xFF94A3B8))),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: Color(0xFFCBD5E1)),
          ],
        ),
      ),
    );
  }
}
