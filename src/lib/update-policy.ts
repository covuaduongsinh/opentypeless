/**
 * Auto-update check + in-app prompt.
 * Keep false for local source/dev usage (avoids GitHub release nag).
 * Set true only if you intentionally want release updates.
 */
export function isAppUpdaterEnabled(): boolean {
  return false
}
