/// Determines whether a local Drift row has pending changes to upload (§5).
///
/// Relying solely on [dirty] and [serverUpdatedAt] avoids coupling dirty
/// detection to device-vs-server clock skew (docs/architecture.md §3.1, §5).
bool isRowDirty({required bool dirty, required DateTime? serverUpdatedAt}) =>
    dirty || serverUpdatedAt == null;
