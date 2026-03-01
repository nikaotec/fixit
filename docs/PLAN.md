# PLAN.md - Fix Registration Auth Error

## Goal
Fix the Firebase Authentication registration error display so that instead of showing raw English error messages like "The email address is already in use by another account.", the app displays user-friendly, localized error messages in Brazilian Portuguese.

## Proposed Changes

### 1. `frontend/lib/providers/user_provider.dart`
- In the `register` method, intercept `FirebaseAuthException`.
- Map common `e.code` values (`email-already-in-use`, `invalid-email`, `operation-not-allowed`, `weak-password`) to localized Brazilian Portuguese strings.
- Example mapping:
  - `email-already-in-use` -> "Este e-mail já está sendo usado por outra conta."
  - `weak-password` -> "A senha fornecida é muito fraca."
  - `invalid-email` -> "O endereço de e-mail é inválido."
  - Default -> "Ocorreu um erro ao criar a conta. Tente novamente."
- Return the mapped string in the `message` field of the result map.
- This ensures the UI in `registration_screen.dart` displays the correct translated message without needing UI structural changes, safely preserving the existing logic.

## Verification Plan

### Automated/Manual Testing
- The orchestrator will use the `test-engineer` to verify that the project still compiles and works.
- We will execute the safety and lint scripts to guarantee no broken code:
  - `python .agent/skills/lint-and-validate/scripts/lint_runner.py .`
  - `python .agent/skills/vulnerability-scanner/scripts/security_scan.py .`
- Manual UI verification: Request the user to attempt creating an account with an already registered email to confirm the new Portuguese error message appears.

## Agents to be Invoked in Phase 2
- **`frontend-specialist`** / **`backend-specialist`**: To safely implement the error mapping in `user_provider.dart`.
- **`test-engineer`**: To run the verification scripts and ensure build safety.
- **`project-planner`**: (Completed - produced this plan).
