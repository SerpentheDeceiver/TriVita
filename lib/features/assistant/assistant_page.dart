import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/chat_provider.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Palette
// ─────────────────────────────────────────────────────────────────────────────

const _bg        = Colors.transparent; // Handled by Scaffold
const _surface   = Colors.white;
const _primary   = Color(0xFF2E7D32);
const _accent    = Color(0xFF43A047);
const _textDark  = Color(0xFF1B3A1E);
const _textMid   = Color(0xFF546A5A);
const _userBubble= Color(0xFF2E7D32);
const _aiBubble  = Color(0xFFE8F5E9);

// ─────────────────────────────────────────────────────────────────────────────
// Page
// ─────────────────────────────────────────────────────────────────────────────

class AssistantPage extends ConsumerStatefulWidget {
  const AssistantPage({super.key});

  @override
  ConsumerState<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends ConsumerState<AssistantPage>
    with TickerProviderStateMixin {
  final _textCtrl   = TextEditingController();
  final _scrollCtrl = ScrollController();
  late final AnimationController _typingCtrl;

  @override
  void initState() {
    super.initState();
    _typingCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(chatProvider.notifier).loadGreeting();
    });
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    _typingCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;
    _textCtrl.clear();
    await ref.read(chatProvider.notifier).sendMessage(text);
    _scrollToBottom();
  }

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Clear Chat',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        content: Text(
          'This will delete the entire conversation and reset memory.',
          style: GoogleFonts.poppins(color: _textMid),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.poppins()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Clear',
                style: GoogleFonts.poppins(
                    color: _accent, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await ref.read(chatProvider.notifier).clearHistory();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(chatProvider.notifier).loadGreeting();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatProvider);

    ref.listen(chatProvider, (prev, next) {
      if (next.messages.length != (prev?.messages.length ?? 0) ||
          next.isTyping != (prev?.isTyping ?? false)) {
        _scrollToBottom();
      }
    });

    final isD = Theme.of(context).brightness == Brightness.dark;
    final bg  = Theme.of(context).scaffoldBackgroundColor;
    final air = isD ? const Color(0xFF1E3320) : const Color(0xFFE8F5E9);
    final textP = isD ? const Color(0xFFE8F5E9) : const Color(0xFF1B3A1E);
    final textS = isD ? const Color(0xFF8EAD91) : const Color(0xFF546A5A);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            _AppBar(onClear: _confirmClear),
            Expanded(
              child: chatState.messages.isEmpty && !chatState.isTyping
                  ? _EmptyState(
                      greeting: chatState.greeting,
                      onQuickAsk: (type) async {
                        await ref.read(chatProvider.notifier).quickAsk(type);
                        _scrollToBottom();
                      },
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: ListView.builder(
                            controller: _scrollCtrl,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            itemCount: chatState.messages.length +
                                (chatState.isTyping ? 1 : 0),
                            itemBuilder: (context, i) {
                              if (i == chatState.messages.length &&
                                  chatState.isTyping) {
                                return _TypingIndicator(ctrl: _typingCtrl);
                              }
                              final msg = chatState.messages[i];
                              return _ChatBubble(
                                  message: msg,
                                  key: ValueKey(
                                      '${msg.timestamp.millisecondsSinceEpoch}'));
                            },
                          ),
                        ),
                        if (chatState.error != null)
                          _ErrorBanner(msg: chatState.error!),
                        _QuickChips(onQuickAsk: (type) async {
                          await ref.read(chatProvider.notifier).quickAsk(type);
                          _scrollToBottom();
                        }),
                      ],
                    ),
            ),
            _InputBar(
              controller: _textCtrl,
              isTyping: chatState.isTyping,
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// App bar
// ─────────────────────────────────────────────────────────────────────────────

class _AppBar extends StatelessWidget {
  const _AppBar({required this.onClear});
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isD = Theme.of(context).brightness == Brightness.dark;
    final textP = isD ? const Color(0xFFE8F5E9) : const Color(0xFF1B3A1E);
    final textS = isD ? const Color(0xFF8EAD91) : const Color(0xFF546A5A);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
      child: Row(
        children: [
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              color: _primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.smart_toy_rounded,
                color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('TriVita AI',
                    style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textP)),
                Text('Health Assistant',
                    style: GoogleFonts.poppins(
                        fontSize: 12, color: textS)),
              ],
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                    width: 7, height: 7,
                    decoration: const BoxDecoration(
                        color: Color(0xFF22C55E),
                        shape: BoxShape.circle)),
                const SizedBox(width: 5),
                Text('Online',
                    style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF16A34A))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: onClear,
            icon: const Icon(Icons.delete_sweep_outlined,
                color: _textMid, size: 22),
            tooltip: 'Clear chat',
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty / welcome state
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyState extends StatefulWidget {
  const _EmptyState({required this.greeting, required this.onQuickAsk});
  final Map<String, dynamic>? greeting;
  final void Function(String) onQuickAsk;

  @override
  State<_EmptyState> createState() => _EmptyStateState();
}

class _EmptyStateState extends State<_EmptyState>
    with SingleTickerProviderStateMixin {
  late AnimationController _floatCtrl;
  late Animation<double> _floatAnim;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _floatAnim = Tween<double>(begin: -8, end: 8).animate(
      CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final greeting = widget.greeting;
    final onQuickAsk = widget.onQuickAsk;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 16),
          AnimatedBuilder(
            animation: _floatAnim,
            builder: (_, child) => Transform.translate(
              offset: Offset(0, _floatAnim.value),
              child: child,
            ),
            child: const Center(
              child: Text('👋', style: TextStyle(fontSize: 50)),
            ),
          ),
          const SizedBox(height: 20),
          Text('Your AI Health Companion',
              style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _textDark)),
          const SizedBox(height: 8),
          Text(
            'Ask me anything about your sleep,\nhydration, nutrition, or goals.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
                fontSize: 14, color: _textMid, height: 1.5),
          ),
          const SizedBox(height: 24),
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Quick Ask',
                style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _textMid)),
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 2.5,
            children: [
              (type: 'sleep',     label: 'Sleep 😴',
               icon: Icons.bedtime_rounded,
               color: const Color(0xFF6C63FF)),
              (type: 'hydration', label: 'Hydration 💧',
               icon: Icons.water_drop_rounded,
               color: const Color(0xFF06B6D4)),
              (type: 'nutrition', label: 'Nutrition 🥗',
               icon: Icons.restaurant_rounded,
               color: const Color(0xFF22C55E)),
              (type: 'progress',  label: 'Goals 🎯',
               icon: Icons.track_changes_rounded,
               color: const Color(0xFFF59E0B)),
            ].map((q) => GestureDetector(
              onTap: () => onQuickAsk(q.type),
              child: Container(
                decoration: BoxDecoration(
                  color: q.color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: q.color.withOpacity(0.25)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(q.icon, color: q.color, size: 18),
                    const SizedBox(width: 8),
                    Text(q.label,
                        style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: q.color)),
                  ],
                ),
              ),
            )).toList(),
          ),
          const SizedBox(height: 28),
          Text('Or just type your question below 👇',
              style:
                  GoogleFonts.poppins(fontSize: 12, color: _textMid)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Quick chips (shown above input while chatting)
// ─────────────────────────────────────────────────────────────────────────────

class _QuickChips extends StatelessWidget {
  const _QuickChips({required this.onQuickAsk});
  final void Function(String) onQuickAsk;

  @override
  Widget build(BuildContext context) {
    const chips = [
      (type: 'sleep',     label: 'Sleep 😴',     color: Color(0xFF6C63FF)),
      (type: 'hydration', label: 'Hydration 💧',  color: Color(0xFF06B6D4)),
      (type: 'nutrition', label: 'Nutrition 🥗',  color: Color(0xFF22C55E)),
      (type: 'progress',  label: 'Goals 🎯',      color: Color(0xFFF59E0B)),
    ];
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final c = chips[i];
          final color = const Color(0xFF2E7D32); // Using brand green for consistency
          return GestureDetector(
            onTap: () => onQuickAsk(c.type),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: color.withOpacity(0.10),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Text(c.label,
                  style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: color)),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Chat bubble
// ─────────────────────────────────────────────────────────────────────────────

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message, super.key});
  final ChatMessageModel message;

  bool get _isUser => message.role == ChatRole.user;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            _isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!_isUser) ...[
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [_primary, Color(0xFF9C8FFC)]),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.smart_toy_rounded,
                  color: Colors.white, size: 16),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.72),
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: _isUser ? _userBubble : (Theme.of(context).brightness == Brightness.dark ? const Color(0xFF243B26) : const Color(0xFFE8F5E9)),
                borderRadius: BorderRadius.only(
                  topLeft:     const Radius.circular(16),
                  topRight:    const Radius.circular(16),
                  bottomLeft:  Radius.circular(_isUser ? 16 : 4),
                  bottomRight: Radius.circular(_isUser ? 4 : 16),
                ),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 2)),
                ],
              ),
              child: Text(
                message.content,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: _isUser ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? const Color(0xFFE8F5E9) : const Color(0xFF1B3A1E)),
                  height: 1.45,
                ),
              ),
            ),
          ),
          if (_isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Typing indicator — three animated dots
// ─────────────────────────────────────────────────────────────────────────────

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator({required this.ctrl});
  final AnimationController ctrl;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: [_primary, Theme.of(context).brightness == Brightness.dark ? const Color(0xFF66BB6A) : const Color(0xFF43A047)]),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.smart_toy_rounded,
                color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark 
                  ? const Color(0xFF1B3A1E) 
                  : const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.only(
                topLeft:     Radius.circular(16),
                topRight:    Radius.circular(16),
                bottomRight: Radius.circular(16),
                bottomLeft:  Radius.circular(4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                  3, (i) => _Dot(ctrl: ctrl, delay: i * 0.25)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.ctrl, required this.delay});
  final AnimationController ctrl;
  final double delay;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (_, __) {
        final t     = (ctrl.value + delay) % 1.0;
        final scale = 0.6 + 0.4 * math.sin(t * math.pi);
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width:  7 * scale,
          height: 7 * scale,
          decoration: BoxDecoration(
            color: _primary.withOpacity(0.6),
            shape: BoxShape.circle,
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Error banner
// ─────────────────────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.msg});
  final String msg;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline,
              color: Color(0xFFEF4444), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Something went wrong. Please try again.',
              style: GoogleFonts.poppins(
                  fontSize: 12, color: const Color(0xFFB91C1C)),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Input bar
// ─────────────────────────────────────────────────────────────────────────────

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.isTyping,
    required this.onSend,
  });
  final TextEditingController controller;
  final bool isTyping;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, -4)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark 
                    ? const Color(0xFF2E3D2F) 
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Theme.of(context).brightness == Brightness.dark 
                    ? const Color(0xFF384939) 
                    : const Color(0xFFE2E8F0)),
              ),
              child: TextField(
                controller: controller,
                maxLines: null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => isTyping ? null : onSend(),
                style: GoogleFonts.poppins(
                    fontSize: 14, color: Theme.of(context).brightness == Brightness.dark 
                        ? const Color(0xFFE8F5E9) 
                        : _textDark),
                decoration: InputDecoration(
                  hintText: 'Ask me anything…',
                  hintStyle: GoogleFonts.poppins(
                      fontSize: 14, color: Theme.of(context).brightness == Brightness.dark 
                        ? const Color(0xFF8EAD91) 
                        : _textMid),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: isTyping ? null : onSend,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 46, height: 46,
              decoration: BoxDecoration(
                color: isTyping ? Colors.grey.withOpacity(0.3) : _primary,
                borderRadius: BorderRadius.circular(14),
                boxShadow: isTyping
                    ? []
                    : [
                        BoxShadow(
                            color: _primary.withOpacity(0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 4))
                      ],
              ),
              child: Icon(
                isTyping
                    ? Icons.hourglass_top_rounded
                    : Icons.send_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
