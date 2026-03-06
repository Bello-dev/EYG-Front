# Architecture Decision Records

This document captures key technical decisions for the MentorHer project.

---

## ADR-001: Riverpod as Single State Management

**Status:** Accepted  
**Date:** 2024-12-01

### Context
The project originally used a mix of `Provider`, `ChangeNotifier`, and raw
`setState`. This made state flow unpredictable and testing difficult.

### Decision
Adopt Riverpod 2.x with `StateNotifier` + immutable state classes as the
single state management solution.

### Consequences
- ✅ Compile-time safe dependency injection
- ✅ Easy to test (no `BuildContext` needed)
- ✅ Immutable state prevents accidental mutation
- ⚠️ Learning curve for team members used to `ChangeNotifier`

---

## ADR-002: GoRouter for Navigation

**Status:** Accepted  
**Date:** 2024-12-01

### Context
The original `onGenerateRoute` switch-case in a single file was becoming
unwieldy and didn't support auth-aware redirects.

### Decision
Migrate to GoRouter 14.x with declarative routes, auth redirects, and deep
link support.

### Consequences
- ✅ Declarative & testable routing
- ✅ Built-in auth guard via `redirect`
- ✅ Deep linking with zero boilerplate
- ⚠️ Requires re-learning navigation patterns

---

## ADR-003: Drift for Offline-First Storage

**Status:** Accepted  
**Date:** 2024-12-01

### Context
Users in areas with limited connectivity need to access mentors, sessions,
and resources without an internet connection.

### Decision
Use Drift (SQLite) for local caching with a `SyncQueue` table for pending
write operations that sync when connectivity returns.

### Consequences
- ✅ Full offline access to cached data
- ✅ Queued writes sync automatically
- ⚠️ Requires generated code (`*.g.dart`)
- ⚠️ Database migrations needed for schema changes

---

## ADR-004: Very Good Analysis for Lint Rules

**Status:** Accepted  
**Date:** 2024-12-01

### Context
Default Flutter lint rules are too lenient for a production app with 6+
engineers.

### Decision
Use `very_good_analysis` as the base, supplemented with 100+ custom rules
covering null safety, documentation, performance, and style.

### Consequences
- ✅ Consistent code style across the team
- ✅ Catches bugs early (unawaited futures, missing returns, etc.)
- ⚠️ Strict rules may slow initial development speed

---

## ADR-005: Firebase Crashlytics for Error Reporting

**Status:** Accepted  
**Date:** 2024-12-01

### Context
Production errors were invisible — users would encounter crashes with no
team visibility.

### Decision
Integrate Firebase Crashlytics for automatic crash reporting. Disabled in
dev/web. `CrashlyticsService` wraps all interactions.

### Consequences
- ✅ Real-time crash reports with stack traces
- ✅ User ID correlation for debugging
- ⚠️ Requires Firebase project setup per platform
- ⚠️ Adds ~1MB to app size

---

## ADR-006: Environment Configuration via dart-define

**Status:** Accepted  
**Date:** 2024-12-01

### Context
API URLs, timeouts, and feature flags need to vary between dev, staging,
and production.

### Decision
Use `--dart-define=FLAVOR=dev|staging|prod` at build time. `EnvConfig`
abstract class reads the compile-time constant.

### Consequences
- ✅ No secrets in source code
- ✅ Tree-shaking removes unused env code
- ✅ Same codebase for all environments
- ⚠️ Must remember to pass `--dart-define` in CI and release builds

---

## ADR-007: GitHub Actions CI/CD

**Status:** Accepted  
**Date:** 2024-12-01

### Context
No automated quality gates existed. Code could be merged without passing
analysis or tests.

### Decision
Two GitHub Actions workflows:
1. `ci.yml` — analyze → test → build (Android/iOS/Web) on push to
   main/develop
2. `pr-checks.yml` — formatting, analysis, tests on every PR

### Consequences
- ✅ Every PR must pass quality gates
- ✅ Automated release builds on main
- ✅ Coverage tracking via Codecov
- ⚠️ macOS runner for iOS builds costs more CI minutes
