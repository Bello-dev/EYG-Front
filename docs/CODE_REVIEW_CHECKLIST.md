# Code Review & Architecture Checklist

Use this checklist for every PR. Reviewers should verify each applicable item
before approving.

---

## 🏗 Architecture

- [ ] Follows feature-first folder structure (`lib/features/<feature>/`)
- [ ] No cross-feature imports (features talk through repositories/services)
- [ ] Business logic lives in providers/notifiers, **not** in widgets
- [ ] Models are immutable with `const` constructors and `copyWith`
- [ ] New providers registered in `service_locator.dart`
- [ ] No `BuildContext` usage outside of widgets

## 🧪 Testing

- [ ] Unit tests cover new logic (providers, repositories, models, utils)
- [ ] Tests use fakes/mocks — no real network calls
- [ ] Edge cases tested (null, empty, error states)
- [ ] Test names clearly describe the scenario (`'returns null when token is expired'`)
- [ ] No `print()` in tests — use `expect()`
- [ ] Overall project coverage ≥ 50% (target: 80%)

## 📐 Code Quality

- [ ] `flutter analyze` passes with zero issues
- [ ] `dart format` applied (no manual formatting)
- [ ] No `print()` calls — use `AppLogger`
- [ ] No `dynamic` types unless truly required
- [ ] All public APIs have `///` doc comments
- [ ] Follows naming conventions:
  - `camelCase` for variables/functions
  - `PascalCase` for types/classes
  - `snake_case` for file names
  - `_private` prefix for non-public members
- [ ] Const constructors used wherever possible
- [ ] No hardcoded strings — use `easy_localization` keys
- [ ] No hardcoded URLs — use `EnvConfig`

## 🔒 Security

- [ ] Tokens stored via `StorageService` (flutter_secure_storage)
- [ ] No secrets committed (`.env`, API keys, etc.)
- [ ] Sensitive data not logged (even with `AppLogger`)
- [ ] API errors don't expose internal details to the UI

## 🧭 Navigation

- [ ] Routes defined in `RoutePaths` (no magic strings)
- [ ] Auth guard redirects work correctly
- [ ] Deep links tested if applicable
- [ ] No `Navigator.push` — use GoRouter

## 🎨 UI / UX

- [ ] Responsive on different screen sizes
- [ ] Loading states shown during async operations
- [ ] Error states shown with retry option
- [ ] Empty states shown when no data
- [ ] Follows Material 3 design system
- [ ] Colors from theme, not hardcoded
- [ ] Accessible: screen reader tested, contrast sufficient

## 📦 Dependencies

- [ ] No unnecessary packages added
- [ ] Package version pinned with `^` in pubspec.yaml
- [ ] License compatible (MIT, BSD, Apache 2.0)
- [ ] `flutter pub outdated` checked — no critical updates pending

## 🔄 State Management

- [ ] Uses Riverpod `StateNotifier` + immutable state classes
- [ ] State classes have `copyWith` for partial updates
- [ ] Error & loading states handled in state class
- [ ] `ref.watch()` in build methods, `ref.read()` in callbacks
- [ ] No `ChangeNotifier` — fully migrated to Riverpod

## 📡 Networking

- [ ] Uses `ApiClient` (Dio) — no direct `http` package calls
- [ ] Error mapping via `ApiException` hierarchy
- [ ] Retry logic for transient failures
- [ ] Offline writes go through `SyncService` queue

## 🌍 i18n / l10n

- [ ] All user-facing strings in `assets/translations/*.json`
- [ ] Both `en.json` and `fr.json` updated
- [ ] Uses `.tr()` extension from `easy_localization`
- [ ] Date/number formatting respects locale

---

## PR Description Template

```markdown
## What does this PR do?
<!-- Brief description of the change -->

## Type of change
- [ ] Bug fix
- [ ] New feature
- [ ] Refactor
- [ ] Documentation
- [ ] CI/CD

## Checklist
- [ ] I have self-reviewed my code
- [ ] I have added tests covering my changes
- [ ] `flutter analyze` passes
- [ ] `flutter test` passes
- [ ] Screenshots attached (for UI changes)

## Related Issues
<!-- Link to issue(s) this PR addresses -->
Closes #
```
