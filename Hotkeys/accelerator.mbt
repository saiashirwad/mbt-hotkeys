///|
/// Accelerator strings: the `"CmdOrCtrl+Shift+K"` form that Electron uses and
/// that `opraying/caps/Hotkeys` stores. The names differ from
/// `Shortcut::parse`: in an accelerator `Delete` deletes forward and
/// `Backspace` is the Mac's delete key.

///|
/// Read an accelerator for macOS, where `CmdOrCtrl` is command. Parts may come
/// in any order and no modifier is required. Accepts every string that
/// `@caps.Hotkeys.parse_accelerator` does, except for keys a Mac has no code
/// for (`Insert`, `F21` to `F24`).
///
/// ```mbt check
/// test {
///   let shortcut = @Hotkeys.Shortcut::from_accelerator("CmdOrCtrl+Shift+K")
///   inspect(shortcut.label(), content="⇧⌘K")
///   debug_inspect(shortcut.to_accelerator(), content="Some(\"Meta+Shift+K\")")
/// }
/// ```
pub fn Shortcut::from_accelerator(
  text : StringView,
) -> Shortcut raise ShortcutError {
  guard !text.trim().is_empty() else { raise EmptyShortcut }
  let seen : Array[String] = []
  let mut mods = Mods::empty()
  let mut code : Int32? = None
  for part in text.split("+") {
    let token = part.trim().to_owned().to_lower()
    let (name, mod) = match token {
      "cmdorctrl" | "commandorcontrol" => ("CmdOrCtrl", Mods::cmd())
      "cmd" | "command" | "meta" | "super" | "win" | "windows" =>
        ("Meta", Mods::cmd())
      "ctrl" | "control" => ("Ctrl", Mods::ctrl())
      "alt" | "option" | "opt" => ("Alt", Mods::opt())
      "shift" => ("Shift", Mods::shift())
      _ => {
        guard accelerator_key(token) is Some(key) else {
          raise UnknownKey(part.trim().to_owned())
        }
        guard code is None else { raise MultipleKeys }
        code = Some(key.code)
        continue
      }
    }
    guard !seen.contains(name) else { raise DuplicateModifier(name) }
    seen.push(name)
    mods = mods | mod
  }
  guard code is Some(code) else { raise MissingKey }
  { code, mods, }
}

///|
/// Write the shortcut as a canonical accelerator: `"Ctrl+Meta+Alt+Shift+K"`.
/// Command is `Meta`, because a shortcut does not record whether it came from
/// `CmdOrCtrl`. `None` for a key accelerators cannot name.
pub fn Shortcut::to_accelerator(self : Shortcut) -> String? {
  guard Key::from_code(self.code) is Some({ accelerator: Some(key), .. }) else {
    return None
  }
  let parts : Array[String] = []
  for
    pair in [
      (Mods::ctrl(), "Ctrl"),
      (Mods::cmd(), "Meta"),
      (Mods::opt(), "Alt"),
      (Mods::shift(), "Shift"),
    ] {
    if self.mods.contains(pair.0) {
      parts.push(pair.1)
    }
  }
  parts.push(key)
  Some(parts.join("+"))
}

///|
/// The key a lowercase accelerator token names.
fn accelerator_key(token : String) -> Key? {
  let name = match token {
    "spacebar" => "space"
    "return" => "enter"
    "esc" => "escape"
    "bs" => "backspace"
    "del" => "delete"
    "pgup" => "pageup"
    "pgdn" => "pagedown"
    "arrowup" => "up"
    "arrowdown" => "down"
    "arrowleft" => "left"
    "arrowright" => "right"
    "-" => "minus"
    "=" | "equals" | "plus" => "equal"
    "[" | "leftbracket" => "bracketleft"
    "]" | "rightbracket" => "bracketright"
    "\\" => "backslash"
    ";" => "semicolon"
    "'" | "apostrophe" => "quote"
    "`" | "grave" => "backquote"
    "," => "comma"
    "." => "period"
    "/" => "slash"
    [.. "key", 'a'..<='z' as c] => c.to_string()
    [.. "digit", '0'..<='9' as c] => c.to_string()
    _ => token
  }
  key_table
  .iter()
  .find_first(key => key.accelerator is Some(a) && a.to_lower() == name)
}
