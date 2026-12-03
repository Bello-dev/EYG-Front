# Omundu 🌟

A mentorship platform helping young people stay in school, grow in leadership, and excel academically. Built with Flutter, backed by a Django REST API.

---

## 📋 Table of Contents

- [Architecture](#architecture)
- [Project Structure](#project-structure)
- [Tech Stack](#tech-stack)
- [Getting Started](#getting-started)
- [Environment Configuration](#environment-configuration)
- [State Management](#state-management)
- [Navigation](#navigation)
- [Testing](#testing)
- [CI/CD](#cicd)
- [Code Style & Linting](#code-style--linting)
- [Contributing](#contributing)
- [Architecture Decision Records](#architecture-decision-records)

---

## 🏗️ Architecture

Omundu follows a **feature-first clean architecture** with clear separation of concerns:

```
┌─────────────────────────────────────────────┐
│                   UI Layer                  │
│   (Views, Widgets, Pages)                   │
├─────────────────────────────────────────────┤
│              State Management               │
│   (Riverpod Providers & Notifiers)          │
├─────────────────────────────────────────────┤
│              Repository Layer               │
│   (Data abstraction, caching)               │
├─────────────────────────────────────────────┤
│              Data Sources                   │
│   (API Client, Local DB, Secure Storage)    │
└─────────────────────────────────────────────┘
```

### Key Principles

| Principle | Implementation |
|---|---|
| **Single State Manager** | Riverpod only (no Provider/ChangeNotifier mix) |
| **Declarative Routing** | GoRouter with auth-aware redirects |
| **Offline-First** | Drift local database + sync queue |
| **Crash Reporting** | Firebase Crashlytics |
| **Environment Safety** | Compile-time flavors (dev/staging/prod) |
| **Strict Linting** | 100+ lint rules enforced |
| **Immutable State** | All state objects use `copyWith` pattern |

---

## 📁 Project Structure

```
lib/
├── main.dart                     # App entry point
├── app.dart                      # Root MaterialApp.router widget
│
├── core/                         # Shared framework code
│   ├── config/                   # Environment configuration
│   │   └── env_config.dart       # Dev/Staging/Prod settings
│   ├── constants/                # App-wide constants
│   │   ├── app_constants.dart    # Strings, durations, sizes
│   │   └── asset_paths.dart      # Asset path references
│   ├── di/                       # Dependency injection
│   │   └── service_locator.dart  # Riverpod service providers
│   ├── extensions/               # Dart extensions
│   ├── logging/                  # Structured logging
│   │   └── app_logger.dart       # Logger (replaces print)
│   ├── network/                  # HTTP layer
│   │   ├── api_client.dart       # Dio HTTP client
│   │   ├── api_endpoints.dart    # Endpoint constants
│   │   ├── api_exceptions.dart   # Typed exceptions
│   │   └── api_interceptors.dart # Auth, error, logging
│   ├── router/                   # GoRouter configuration
│   │   └── app_router.dart       # Route definitions + guards
│   ├── theme/                    # Design system
│   │   ├── app_colors.dart       # Brand & semantic colors
│   │   ├── app_text_styles.dart  # Typography
│   │   └── app_theme.dart        # Light & dark themes
│   └── widgets/                  # Shared reusable widgets
│
├── features/                     # Feature modules
│   ├── auth/                     # Authentication
│   │   ├── model/                # Data models
│   │   ├── providers/            # Riverpod state providers
│   │   ├── view/                 # Screens/pages
│   │   └── widgets/              # Feature-specific widgets
│   ├── home/                     # Dashboard/home
│   ├── mentorship/               # Mentor matching & sessions
│   ├── goals/                    # Goal tracking
│   ├── chat/                     # Messaging
│   ├── resources/                # Educational resources
│   ├── notifications/            # Push notifications
│   ├── onboarding/               # First-time user flow
│   ├── profile/                  # User profile
│   └── settings/                 # App settings
│
├── repositories/                 # Data abstraction layer
│   ├── auth_repository.dart
│   └── mentor_repository.dart
│
├── services/                     # Platform services
│   └── storage_service.dart      # Secure token storage
│
└── utils/                        # Pure utilities
    ├── helpers.dart               # Date, string, UI helpers
    ├── validators.dart            # Form validation
    └── otp_validators.dart        # Phone/OTP validation

test/                             # Test suite
├── unit/                         # Unit tests
│   ├── core/                     # Core utilities tests
│   ├── repositories/             # Repository tests
│   └── services/                 # Service tests
├── features/                     # Feature provider tests
└── widget_test.dart              # Widget smoke test
```

---

## 🛠 Tech Stack

| Category | Technology |
|---|---|
| **Framework** | Flutter 3.x (Dart 3.10+) |
| **State Management** | Riverpod 2.x (StateNotifier pattern) |
| **Navigation** | GoRouter 14.x (declarative) |
| **HTTP Client** | Dio 5.x with interceptors |
| **Local Database** | Drift 2.x (SQLite) |
| **Secure Storage** | flutter_secure_storage |
| **Crash Reporting** | Firebase Crashlytics |
| **Localization** | easy_localization (EN/FR) |
| **Linting** | flutter_lints + very_good_analysis |
| **Testing** | flutter_test + mocktail |
| **CI/CD** | GitHub Actions |

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK >= 3.10.4
- Dart SDK >= 3.10.4
- Android Studio / Xcode (for platform builds)
- A running Django backend (see backend repo)

### Setup

```bash
# Clone the repository
git clone https://github.com/your-org/Omundu-FrontEnd.git
cd Omundu-FrontEnd

# Install dependencies
flutter pub get

# Run code generation (Drift, Freezed, JSON serializable)
dart run build_runner build --delete-conflicting-outputs

# Run in development mode
flutter run --dart-define=FLAVOR=dev

# Run in production mode
flutter run --release --dart-define=FLAVOR=prod
```

---

## ⚙️ Environment Configuration

Use compile-time flavors via `--dart-define`:

| Flavor | API Base URL | Logging |
|---|---|---|
| `dev` | `http://localhost:8000/api` | ✅ Verbose |
| `staging` | `https://staging-api.mentorher.com/api` | ✅ Verbose |
| `prod` | `https://api.mentorher.com/api` | ❌ Warnings only |

```bash
# Development
flutter run --dart-define=FLAVOR=dev

# Staging
flutter run --dart-define=FLAVOR=staging

# Production
flutter run --release --dart-define=FLAVOR=prod
```

### Android release APK (arm64, signed)

1. Ensure `android/key.properties` points to `android/app/mentorher-release.jks` (see `android/key.properties.example`).
2. Build an optimized release APK:

```bash
flutter build apk --release \
  --target-platform android-arm64 \
  --obfuscate \
  --split-debug-info=build/debug-info \
  --dart-define=FLAVOR=prod
```

The output is `build/app/outputs/flutter-apk/app-release.apk` (~29 MB measured with arm64 + R8 + no PDFium).

**Build notes**

- Keep icon tree shaking enabled for release builds. Use static icon constants so Flutter can retain the glyphs the app needs. Bundling the full icon fonts increased the Play download by about 16 MB.
- The ARM64 APK above is for device testing only. For Google Play, run `flutter build appbundle --release --dart-define=FLAVOR=prod` without restricting the target architectures.
- **DWARF warning** (`The generated ELF library contains unobfuscated DWARF…`) — Shown when `--obfuscate` runs without stripping debug sections from `libapp.so`. You already pass `--split-debug-info=…`, which stores Dart symbols for Crashlytics/stack traces. The log line is informational on recent Flutter SDKs; it is not a failed build. To verify the shipped APK: `readelf -S libapp.so | grep debug` inside the APK should show no `.debug_*` sections, or only what you intentionally ship. There is no public `flutter build --strip` flag (strip is internal to `gen_snapshot`).

Optional TLS pinning: pass `--dart-define=API_TLS_PIN_SHA256=<base64-cert-der>` when a pin is configured.

---

## 🧠 State Management

**Riverpod** is the single source of truth for all state. We do NOT use `ChangeNotifier`, `Provider` (the package), or `setState` for business logic.

### Provider Types Used

| Type | Use Case |
|---|---|
| `Provider` | Singletons (services, repos, API client) |
| `StateNotifierProvider` | Mutable state with business logic |
| `FutureProvider` | One-shot async data |
| `StreamProvider` | Real-time data streams |

### Example Pattern

```dart
// Define state
class HomeState { ... }

// Define notifier with business logic
class HomeNotifier extends StateNotifier<HomeState> {
  HomeNotifier() : super(const HomeState());
  Future<void> loadDashboard() async { ... }
}

// Create provider
final homeProvider = StateNotifierProvider<HomeNotifier, HomeState>((ref) {
  return HomeNotifier();
});

// Use in widget
class HomeView extends ConsumerWidget {
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homeProvider);
    return Text(state.quoteOfTheDay ?? '');
  }
}
```

---

## 🧭 Navigation

Uses **GoRouter** with declarative route definitions and auth-aware redirects.

```dart
// Navigate
context.go(RoutePaths.home);
context.push(RoutePaths.mentorDetailPath('123'));

// With parameters
context.goNamed('mentorDetail', pathParameters: {'id': '123'});
```

---

## 🧪 Testing

```bash
# Run all tests
flutter test

# Run with coverage
flutter test --coverage

# Run specific test file
flutter test test/unit/core/validators_test.dart
```

### Test Structure

- **Unit tests**: Pure Dart logic (validators, helpers, models, repositories)
- **Provider tests**: Riverpod state notifier behavior
- **Widget tests**: Widget rendering and interaction
- **Integration tests**: Full user flows

---

## 🔄 CI/CD

GitHub Actions runs on every PR and push to `main`:

1. **Analyze** - `flutter analyze` (strict lint rules)
2. **Test** - `flutter test --coverage` (minimum 50% coverage)
3. **Build** - APK/IPA build verification

See [.github/workflows/ci.yml](.github/workflows/ci.yml).

---

## 📏 Code Style & Linting

- **100+ lint rules** enforced via `analysis_options.yaml`
- `prefer_single_quotes`, `require_trailing_commas`, `avoid_print`
- Auto-fix: `dart fix --apply`
- All `print()` calls replaced with `AppLogger`

---

## 🤝 Contributing

1. Create a feature branch from `main`
2. Follow the architecture patterns in this README
3. Ensure `flutter analyze` passes with zero issues
4. Write tests for new features (minimum 80% coverage)
5. Submit a PR with a clear description

### PR Checklist

- [ ] `flutter analyze` passes
- [ ] `flutter test` passes
- [ ] New features have unit tests
- [ ] No `print()` statements (use `AppLogger`)
- [ ] No `Provider` package usage (use Riverpod)
- [ ] State objects are immutable with `copyWith`
- [ ] Navigation uses GoRouter (`context.go/push`)

---

## 📜 Architecture Decision Records

### ADR-001: Riverpod as Single State Manager
**Decision**: Use Riverpod exclusively, remove Provider package.
**Rationale**: Avoids confusion from mixed patterns, better testability, compile-safe providers.

### ADR-002: GoRouter for Navigation
**Decision**: Replace `onGenerateRoute` switch-case with GoRouter.
**Rationale**: Declarative routing, built-in deep linking, auth-aware redirects, type-safe parameters.

### ADR-003: Environment Flavors
**Decision**: Use `--dart-define=FLAVOR` for environment separation.
**Rationale**: No runtime overhead, compile-time safety, prevents production API leaks in dev.

### ADR-004: Drift for Offline-First
**Decision**: Use Drift (SQLite) for local data persistence.
**Rationale**: Type-safe queries, reactive streams, migration support, good for offline caching.

### ADR-005: Structured Logging
**Decision**: Replace all `print()` with `AppLogger`.
**Rationale**: Log levels, disabled in production, structured output, easier debugging.

---

## 📄 License

This project is proprietary. All rights reserved.
