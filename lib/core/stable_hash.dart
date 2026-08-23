/// FNV-1a. Dart's `String.hashCode` is not guaranteed to be stable between
/// runs, and artwork must redraw identically after a restart — so prompts are
/// hashed with this instead.
int stableHash(String input) {
  var hash = 0x811c9dc5;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash;
}
