# Upstream Sync v1.1.96 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Synchronize local `main` and `origin/main` with `upstream/main` (v0.1.42 -> v1.1.96, 79 commits) while preserving all custom features from commit `13f9f4e` (full Vietnamese UI + Rust support, Vietnamese default locale, disabled auto-update nag for local source/dev usage, and Windows `run.bat`/`run.ps1` launchers).

**Architecture:** Perform a standard `git merge upstream/main` into `main` so `origin/main` history is preserved without force-pushing. Resolve overlapping files cleanly in favor of upstream architecture (`v1.1.96`), then re-apply and expand Vietnamese localization across both the expanded frontend i18n modules (`1329` keys in `en.json` plus `onboardingPractice`, `personalization`, `personalizationErrors`, `personalizationReferences`) and Rust backend (`tray.rs`, `commands/config.rs`, `llm/polish_locale.rs`, `llm/prompt.rs`, `storage/mod.rs`), and keep `src/lib/update-policy.ts` gating `UpdatePrompt`.

**Tech Stack:** React 19, TypeScript, Vite 8, Vitest, i18next 26, Tauri 2.12.1, Rust 1.90+ (`cargo test`).

## Global Constraints

- All implementation plans from this point onward live under `docs/plans/`.
- Do not rewrite `origin/main` history (no `push --force`); merge `upstream/main` cleanly.
- Maintain 100% leaf-key parity and placeholder variable parity across `en.json` and `vi.json`.
- All frontend unit tests (`npm test`), lint/typecheck/build (`npm run lint`, `npm run format:check`, `npm run build`), and Rust tests (`cargo test`) must pass after final edits.
- Keep `run.bat` and `run.ps1` compatible with v1.1.96 (`npm run tauri dev`, Vite port `1420`, `src-tauri/target/debug/opentypeless.exe`).

## Review Focus

- `src/i18n/__tests__/sourceMessageCoverage.test.ts` and `localeParity.test.ts`: any missing key or mismatched `{{var}}` placeholder in `vi.json`, `onboardingPractice.ts`, `personalization.ts`, `personalizationErrors.ts`, or `personalizationReferences.ts` will fail CI.
- `src/i18n/__tests__/storageInitialization.test.ts` and `documentLanguage.test.ts`: default `'vi'` vs `'en'` assertions when `localStorage` is unavailable or restricted must match intentional behavior.
- `src-tauri/src/tray.rs`, `src-tauri/src/commands/config.rs`, `src-tauri/src/llm/polish_locale.rs`, `src-tauri/src/llm/prompt.rs`: Rust tests iterate all supported UI languages and verify embedded JSON metadata + tray labels + polish prompt localization.
- `src/components/UpdatePrompt.tsx` and `src/components/__tests__/UpdatePrompt.test.tsx`: upstream refactored `UpdatePrompt` to use `src/lib/appUpdater.ts` (`checkAndDownloadSilently`); `isAppUpdaterEnabled()` must block automatic background update checks without breaking `CheckUpdateDialog` or upstream `UpdatePrompt` tests.
- `src/components/*/__tests__/*` importing `UI_LANGUAGES`: adding `'vi'` to `UI_LANGUAGES` expands parameterized test suites (`AccountPage`, `AskPanel`, `CapsuleLanguage`, `PracticeControls`, `QuickTestStep`) — all must pass with Vietnamese copy.

---

### Task 1: Merge `upstream/main` and resolve baseline conflicts

**Files:**
- Merge `upstream/main` (`994195d` / v1.1.96) into `main`
- Resolve conflicts in: `package-lock.json`, `src-tauri/src/storage/mod.rs`, `src-tauri/src/tray.rs`, `src/components/Onboarding/WelcomeStep.tsx`, `src/components/Settings/AboutPane.tsx`, `src/components/UpdatePrompt.tsx`, `src/components/__tests__/UpdatePrompt.test.tsx`, `src/i18n/__tests__/errors.test.ts`, `src/i18n/__tests__/localeParity.test.ts`, `src/i18n/index.ts`, `src/lib/constants.ts`, `src/stores/appStore.ts`

- [x] **Step 1: Start merge with `--no-commit` so conflicts can be inspected and resolved cleanly**
- [x] **Step 2: Accept `upstream/main` baseline for `package.json`, `package-lock.json`, `AboutPane.tsx` (language selector moved to `GeneralPane.tsx` in upstream)**
- [x] **Step 3: Run `npm install` to sync `node_modules` with v1.1.96 dependencies**

---

### Task 2: Update Vietnamese Frontend Localization & Defaults

**Files:**
- Modify: `src/i18n/locales/vi.json`
- Modify: `src/i18n/onboardingPractice.ts`
- Modify: `src/i18n/personalization.ts`
- Modify: `src/i18n/personalizationErrors.ts`
- Modify: `src/i18n/personalizationReferences.ts`
- Modify: `src/i18n/index.ts`
- Modify: `src/lib/constants.ts`
- Modify: `src/stores/appStore.ts`
- Modify: `src/components/Onboarding/WelcomeStep.tsx`
- Modify: `src/components/Settings/GeneralPane.tsx`
- Modify: `src/hooks/usePreviewLanguage.ts`
- Modify: `src/i18n/__tests__/errors.test.ts`
- Modify: `src/i18n/__tests__/localeParity.test.ts`
- Modify: `src/i18n/__tests__/upgradeBenefits.test.ts`
- Modify: `src/i18n/__tests__/documentLanguage.test.ts`
- Modify: `src/i18n/__tests__/onboardingPractice.test.ts`
- Modify: `src/i18n/__tests__/personalizationLocales.test.ts`
- Modify: `src/i18n/__tests__/storageInitialization.test.ts`

- [x] **Step 1: Translate and align `src/i18n/locales/vi.json` with all 1,329 keys from `en.json` (preserve existing translations where English did not change, translate all 607 added and 11 changed keys, remove 36 obsolete keys, preserve `{{var}}` placeholders)**
- [x] **Step 2: Add `'vi'` translations to `onboardingPractice.ts` (`values`, `modeSentences`, `controls`), `personalization.ts`, `personalizationErrors.ts`, and `personalizationReferences.ts`**
- [x] **Step 3: Register `vi` in `src/i18n/index.ts` (import `vi`, merge `onboardingPracticeMessages.vi` and `personalizationMessages.vi`, add `'vi'` to `supportedLngs`, default `getInitialLanguage()` to `'vi'`), `src/lib/constants.ts` (`UI_LANGUAGES`), `src/stores/appStore.ts` (`ui_language: 'vi'`), `WelcomeStep.tsx`, `GeneralPane.tsx`, and `usePreviewLanguage.ts` fallback**
- [x] **Step 4: Include `'vi'` in all i18n unit test files and align `storageInitialization.test.ts` with `'vi'` default**

---

### Task 3: Update Rust Backend Vietnamese Localization & Defaults

**Files:**
- Modify: `src-tauri/src/storage/mod.rs` (`AppConfig::default().ui_language = "vi".to_string()`)
- Modify: `src-tauri/src/tray.rs` (`"vi"` arm in `get_tray_labels`, `"vi"` fallback in `tray_language`, add `"vi"` to `every_tray_language_has_menu_labels` and `tray_labels_include_vietnamese`)
- Modify: `src-tauri/src/commands/config.rs` (`"vi" => include_str!("../../../src/i18n/locales/vi.json")` + test coverage)
- Modify: `src-tauri/src/llm/polish_locale.rs` (`"vi" => PolishLocale { ... }`)
- Modify: `src-tauri/src/llm/prompt.rs` (`language_examples("vi")` + `ordinary_dictation_selects_native_core_rules_for_every_non_english_ui_language` test)

- [x] **Step 1: Update `storage/mod.rs` default `ui_language` to `"vi"`**
- [x] **Step 2: Update `tray.rs` with full 18-field Vietnamese `TrayLabels` and `"vi"` fallback + tests**
- [x] **Step 3: Add `"vi"` to `commands/config.rs`, `llm/polish_locale.rs`, and `llm/prompt.rs` + unit tests**

---

### Task 4: Preserve Local Update Policy & Windows Launchers

**Files:**
- Verify: `run.bat`, `run.ps1`, `src/lib/update-policy.ts`
- Modify: `src/components/UpdatePrompt.tsx`
- Modify: `src/components/__tests__/UpdatePrompt.test.tsx`

- [x] **Step 1: Integrate `isAppUpdaterEnabled()` into upstream `UpdatePrompt.tsx` so auto-check on mount/focus and banner UI stay disabled when `isAppUpdaterEnabled()` is `false`**
- [x] **Step 2: Update `src/components/__tests__/UpdatePrompt.test.tsx` to preserve all upstream tests (mocking `isAppUpdaterEnabled` to `true` per test) plus verify disabled behavior when `false`**
- [x] **Step 3: Verify `run.bat` and `run.ps1` match v1.1.96 scripts and Vite port `1420`**

---

### Task 5: Full Verification, Commit, and GitHub Sync

- [x] **Step 1: Run `npm test`, `npm run lint`, `npm run format:check`, and `npm run build`**
- [x] **Step 2: Run `cargo test` in `src-tauri`**
- [x] **Step 3: Commit the merge and plan, then `git push origin main` and verify local/remote sync**
