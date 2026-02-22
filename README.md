# 🏥 TriVita Frontend

> Premium AI-Powered Health & Wellness Flutter Application

TriVita Frontend is the user-facing mobile application of the TriVita ecosystem. It delivers a modern, high-fidelity health tracking experience powered by AI insights, predictive analytics visualization, and real-time cloud synchronization.

This document explains the complete frontend architecture and structure.

---

# 📁 Frontend Folder Structure

```
Frontend/
├── lib/
│   ├── features/
│   ├── providers/
│   ├── services/
│   ├── models/
│   ├── core/
│   ├── navigation/
│   └── main.dart
├── assets/
├── pubspec.yaml
└── README.md
```

---

# 📱 lib/ (Application Core)

The `lib/` directory follows a Feature-Driven + Layered Architecture to maintain scalability and clean separation of concerns.

---

## 1️⃣ features/

Contains domain-based UI modules and interactive screen logic.

Each feature includes:
- UI screens
- Domain widgets
- Provider integration
- API triggers

### Key Modules

### Dashboard
- Real-time wellness score
- Sleep quality summary
- Hydration progress ring
- Nutrition overview
- Quick log actions

### Sleep Module
- Sleep logging interface
- Quality input selection
- AI sleep insights display
- Weekly trend charts

### Hydration Module
- 250ml quick water logging
- Daily target tracking
- Visual progress indicators
- AI hydration suggestions

### Nutrition Module
- Meal logging
- Macro breakdown display
- Target comparison view
- AI nutrition feedback

### Assistant
- Context-aware AI chatbot UI
- Structured health query responses
- Chat bubble interface

### Onboarding
- Profile setup wizard
- Target calculation inputs
- Sleep schedule configuration
- Notification preferences

### Profile & Settings
- Dark mode toggle (cloud synced)
- Notification master toggles
- Account management
- Logout handling

---

## 2️⃣ providers/

State management layer powered by Riverpod.

Responsibilities:
- Health logs state handling
- Wellness score state
- Predictive analytics state
- AI chat state
- Theme persistence
- Notification preference sync
- API loading and error states

Ensures reactive UI updates and predictable state transitions.

---

## 3️⃣ services/

Handles all external integrations.

### HealthApiService
- REST API communication
- JSON parsing
- Error handling
- Authentication header management

### FcmService
- Device token registration
- Backend token sync
- Foreground notification handling

### NotificationService
- Local OS notifications
- Deep linking to feature screens

### AuthService
- Firebase authentication
- Google Sign-In
- Email/password login
- Secure logout

---

## 4️⃣ models/

Defines structured data contracts between frontend and backend.

Responsibilities:
- JSON serialization/deserialization
- Type-safe health log models
- Wellness score models
- Predictive analysis models
- Notification preference models

Ensures backend compatibility and reduced runtime errors.

---

## 5️⃣ core/

Design system and shared foundation layer.

### Theme
- Emerald Green primary palette
- Deep Teal accents
- Full Dark Mode support
- Material 3 compatibility

### Shared Widgets
- Custom cards
- Progress rings
- Health meters
- Styled toggles
- Premium buttons
- AI chat bubbles

### Constants
- API base URL
- Animation durations
- Padding standards
- Shared layout values

---

## 6️⃣ navigation/

Centralized routing logic.

- Named routes
- Bottom navigation
- Screen transitions
- Auth-guarded routes
- Notification deep linking

---

## 7️⃣ main.dart

Application entry point.

Handles:
- Flutter binding initialization
- Firebase initialization
- FCM configuration
- Notification channel setup
- Theme loading
- ProviderScope setup
- Initial route resolution

Ensures stable and predictable app boot sequence.

---

# 🔄 Real-Time Synchronization Flow

1. User logs activity
2. Provider updates local state
3. API request sent to backend
4. Backend recalculates wellness scores
5. Updated data returned
6. UI rebuilds automatically

Maintains full parity between mobile app and cloud backend.

---

# 🔔 Micro-Logging Integration

The frontend integrates directly with the 16-slot backend scheduler.

- Receives push notification
- Opens relevant module
- Displays quick log UI
- Submits structured data
- Updates dashboard instantly

Designed to reduce logging fatigue and improve consistency.

---

# 🛠️ Setup Guide

## Prerequisites
- Flutter SDK 3.11+
- Firebase project configured
- Android Studio or VS Code

## Install Dependencies

```
flutter pub get
```

## Firebase Setup

Android:
Place `google-services.json` inside `android/app/`

iOS:
Place `GoogleService-Info.plist` inside `ios/Runner/`

Enable Firebase Authentication and Firebase Cloud Messaging.

## Run Application

```
flutter run
```

---

# 🏗️ Technical Stack

- Framework: Flutter (Dart)
- Architecture: Feature-Driven + Layered
- State Management: Riverpod
- Authentication: Firebase Auth
- Push Notifications: Firebase Cloud Messaging
- Networking: HTTP / JSON
- Charts: fl_chart
- Typography: Google Fonts (Poppins)
- Design System: Material 3

---