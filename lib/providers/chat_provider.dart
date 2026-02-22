import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';
import 'user_provider.dart';

enum ChatRole { user, assistant }

class ChatMessageModel {
  final ChatRole role;
  final String content;
  final DateTime timestamp;

  ChatMessageModel({
    required this.role,
    required this.content,
    required this.timestamp,
  });
}

// Chat State

class ChatState {
  final List<ChatMessageModel> messages;
  final bool isTyping;          // AI is generating a reply
  final String? error;
  final Map<String, dynamic>? greeting;   // from GET /chatbot/greeting
  final bool greetingLoaded;

  const ChatState({
    this.messages = const [],
    this.isTyping = false,
    this.error,
    this.greeting,
    this.greetingLoaded = false,
  });

  ChatState copyWith({
    List<ChatMessageModel>? messages,
    bool? isTyping,
    String? error,
    bool clearError = false,
    Map<String, dynamic>? greeting,
    bool? greetingLoaded,
  }) {
    return ChatState(
      messages:        messages       ?? this.messages,
      isTyping:        isTyping       ?? this.isTyping,
      error:           clearError ? null : (error ?? this.error),
      greeting:        greeting       ?? this.greeting,
      greetingLoaded:  greetingLoaded ?? this.greetingLoaded,
    );
  }
}

// Chat Notifier

class ChatNotifier extends StateNotifier<ChatState> {
  final HealthApiService _api;

  ChatNotifier(this._api) : super(const ChatState());

  /// Load the personalised greeting on page open.
  Future<void> loadGreeting() async {
    if (state.greetingLoaded) return;
    try {
      final data = await _api.getChatGreeting();
      state = state.copyWith(greeting: data, greetingLoaded: true);
    } catch (e) {
      // Silently ignore greeting failure — chat still works
      state = state.copyWith(greetingLoaded: true);
    }
  }

  /// Send a user message and await the AI reply.
  Future<void> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    // Append user bubble immediately
    final userMsg = ChatMessageModel(
      role:      ChatRole.user,
      content:   trimmed,
      timestamp: DateTime.now(),
    );
    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isTyping: true,
      clearError: true,
    );

    try {
      final resp = await _api.sendChatMessage(trimmed);
      final aiText = resp['response'] as String? ?? '…';
      final aiMsg = ChatMessageModel(
        role:      ChatRole.assistant,
        content:   aiText,
        timestamp: DateTime.now(),
      );
      state = state.copyWith(
        messages: [...state.messages, aiMsg],
        isTyping: false,
      );
    } catch (e) {
      state = state.copyWith(
        isTyping: false,
        error: e.toString(),
      );
    }
  }

  /// Tap one of the quick-ask chips.
  Future<void> quickAsk(String questionType) async {
    // Map type → display label
    const labels = {
      'sleep':      'How has my sleep been?',
      'hydration':  'Am I drinking enough water?',
      'nutrition':  "How's my nutrition today?",
      'progress':   "How are my health goals?",
    };

    final displayText = labels[questionType] ?? questionType;
    final userMsg = ChatMessageModel(
      role:      ChatRole.user,
      content:   displayText,
      timestamp: DateTime.now(),
    );
    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isTyping: true,
      clearError: true,
    );

    try {
      final resp = await _api.quickAsk(questionType);
      final aiText = resp['response'] as String? ?? '…';
      final aiMsg = ChatMessageModel(
        role:      ChatRole.assistant,
        content:   aiText,
        timestamp: DateTime.now(),
      );
      state = state.copyWith(
        messages: [...state.messages, aiMsg],
        isTyping: false,
      );
    } catch (e) {
      state = state.copyWith(
        isTyping: false,
        error: e.toString(),
      );
    }
  }

  /// Clear chat memory and reset the local list.
  Future<void> clearHistory() async {
    try {
      await _api.clearChatHistory();
      state = const ChatState(greetingLoaded: false);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

// Chat Provider
final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return ChatNotifier(api);
});
