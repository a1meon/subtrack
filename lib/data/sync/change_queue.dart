/// Queue of local changes awaiting upload (docs/architecture.md §5).
///
/// TODO(B3): backed by the `dirty` column; 2 s debounce after local writes.
class ChangeQueue {}
