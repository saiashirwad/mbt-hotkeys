///|
/// A key pressed together with modifiers.
#derive(Eq, Debug)
pub(all) struct Shortcut {
  /// Virtual key code, one of the `KEY_*` constants.
  code : Int32
  mods : Mods
}

///|
/// Why a shortcut or accelerator string could not be read.
#derive(Eq, Debug)
pub(all) suberror ShortcutError {
  EmptyShortcut
  UnknownKey(String)
  UnknownModifier(String)
  MissingPrimaryModifier
  MissingKey
  MultipleKeys
  DuplicateModifier(String)
}

///|
pub impl Show for ShortcutError with fn output(self, logger) {
  match self {
    EmptyShortcut => logger.write_string("empty shortcut")
    UnknownKey(k) => logger.write_string("unknown key '\{k}'")
    UnknownModifier(m) => logger.write_string("unknown modifier '\{m}'")
    MissingPrimaryModifier =>
      logger.write_string("shortcut requires cmd, opt, or ctrl")
    MissingKey => logger.write_string("shortcut has no key")
    MultipleKeys => logger.write_string("shortcut has more than one key")
    DuplicateModifier(m) => logger.write_string("modifier '\{m}' is repeated")
  }
}

///|
/// Read a global shortcut such as `"ctrl+cmd+n"` or `"⌘+⌥+return"`. The key
/// comes last, case does not matter, and at least one of cmd, opt or ctrl is
/// required.
///
/// ```mbt check
/// test {
///   let shortcut = @Hotkeys.Shortcut::parse("cmd+ctrl+N")
///   inspect(shortcut.label(), content="⌃⌘N")
///   inspect(shortcut.format(), content="ctrl+cmd+n")
/// }
/// ```
pub fn Shortcut::parse(text : StringView) -> Shortcut raise ShortcutError {
  let lower = text.trim().to_owned().to_lower()
  guard lower.split("+").collect() is [.. names, last] && !lower.is_empty() else {
    raise EmptyShortcut
  }
  guard Key::from_name(last) is Some(key) else {
    raise UnknownKey(last.to_owned())
  }
  let mut mods = Mods::empty()
  for name in names {
    mods = mods |
      (match name {
        "cmd" | "command" | "⌘" => Mods::cmd()
        "opt" | "option" | "alt" | "⌥" => Mods::opt()
        "ctrl" | "control" | "⌃" => Mods::ctrl()
        "shift" | "⇧" => Mods::shift()
        _ => raise UnknownModifier(name.to_owned())
      })
  }
  guard mods.has_primary() else { raise MissingPrimaryModifier }
  { code: key.code, mods, }
}

///|
/// Write the shortcut as text that `Shortcut::parse` reads back, with the
/// modifiers in a fixed order: `"ctrl+opt+shift+cmd+n"`.
pub fn Shortcut::format(self : Shortcut) -> String {
  let parts = [ for m in modifiers if self.mods.contains(m.0) => m.1 ]
  if Key::from_code(self.code) is Some(key) {
    parts.push(key.name)
  }
  parts.join("+")
}

///|
/// One label per key, in the order macOS writes them: `["⌃", "⌘", "N"]`.
pub fn Shortcut::keycaps(self : Shortcut) -> Array[String] {
  let caps = [ for m in modifiers if self.mods.contains(m.0) => m.2 ]
  if Key::from_code(self.code) is Some(key) {
    caps.push(key.label)
  }
  caps
}

///|
/// The shortcut on one line, as a menu writes it: `"⌃⌘N"`.
pub fn Shortcut::label(self : Shortcut) -> String {
  self.keycaps().join("")
}

///|
/// The `keyEquivalent` of a menu item for this shortcut, next to the
/// modifiers in `mods.event_flags()`. `None` for a key with no printed
/// character, such as Return or F5.
pub fn Shortcut::menu_key(self : Shortcut) -> String? {
  match Key::from_code(self.code) {
    Some({ name, .. }) if name.length() == 1 => Some(name)
    _ => None
  }
}
