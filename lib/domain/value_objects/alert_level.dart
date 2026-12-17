/// Due-date alert level (docs/architecture.md §3.2, docs/design/01 §2.2).
enum AlertLevel {
  /// Overdue, or ≤ [AlertThresholds.dangerDays] days left.
  danger,

  /// Up to [AlertThresholds.warningDays] days left.
  warning,

  /// More than [AlertThresholds.warningDays] days left.
  ok,

  /// Paused, or auto-renew off and overdue for more than 30 days (§3.2).
  muted,
}
