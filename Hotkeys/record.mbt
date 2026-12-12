///|
/// What a key press means to a field that is recording a shortcut.
#derive(Eq, Debug)
pub(all) enum Recorded {
  /// Escape: stop recording and keep the old shortcut.
  Cancel
  /// Delete on its own: remove the shortcut.
  Clear
  /// A shortcut that can be registered.
  Bind(Shortcut)
  /// Not a shortcut yet: keep recording.
  Ignore
}

///|
/// Read one key press while recording.
pub fn record(code : Int32, mods : Mods) -> Recorded {
  if code == KEY_ESCAPE {
    Cancel
  } else if code == KEY_DELETE && mods.is_empty() {
    Clear
  } else if mods.has_primary() && Key::from_code(code) is Some(_) {
    Bind({ code, mods, })
  } else {
    Ignore
  }
}
