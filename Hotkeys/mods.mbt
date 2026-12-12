///|
/// A set of modifier keys, stored as Carbon modifier bits.
#derive(Eq, Debug)
pub struct Mods(Int32)

///|
pub fn Mods::empty() -> Mods {
  Mods(0)
}

///|
pub fn Mods::cmd() -> Mods {
  Mods(0x100)
}

///|
pub fn Mods::shift() -> Mods {
  Mods(0x200)
}

///|
pub fn Mods::opt() -> Mods {
  Mods(0x800)
}

///|
pub fn Mods::ctrl() -> Mods {
  Mods(0x1000)
}

///|
/// The modifiers in the order macOS writes them: name, glyph, and bit in
/// `NSEvent.modifierFlags`.
let modifiers : ReadOnlyArray[(Mods, String, String, Int64)] = [
  (Mods::ctrl(), "ctrl", "⌃", 1L << 18),
  (Mods::opt(), "opt", "⌥", 1L << 19),
  (Mods::shift(), "shift", "⇧", 1L << 17),
  (Mods::cmd(), "cmd", "⌘", 1L << 20),
]

///|
/// Read Carbon modifier bits, dropping Caps Lock and anything else.
pub fn Mods::from_bits(bits : Int32) -> Mods {
  Mods(bits & (0x100 | 0x200 | 0x800 | 0x1000))
}

///|
/// Carbon modifier bits, as `RegisterEventHotKey` takes them.
pub fn Mods::bits(self : Mods) -> Int32 {
  self.0
}

///|
/// Read `NSEvent.modifierFlags` or `CGEventFlags` bits (both use the same
/// ones), dropping Caps Lock, fn and the left/right bits.
pub fn Mods::from_event_flags(flags : Int64) -> Mods {
  let mut mods = Mods::empty()
  for m in modifiers {
    if (flags & m.3) != 0L {
      mods = mods | m.0
    }
  }
  mods
}

///|
/// The same set as `NSEvent.modifierFlags` / `CGEventFlags` bits.
pub fn Mods::event_flags(self : Mods) -> Int64 {
  let mut flags = 0L
  for m in modifiers {
    if self.contains(m.0) {
      flags = flags | m.3
    }
  }
  flags
}

///|
pub impl BitOr for Mods with fn lor(self, other) {
  Mods(self.0 | other.0)
}

///|
/// Whether any modifier of `flag` is in the set.
pub fn Mods::contains(self : Mods, flag : Mods) -> Bool {
  (self.0 & flag.0) != 0
}

///|
pub fn Mods::is_empty(self : Mods) -> Bool {
  self.0 == 0
}

///|
/// Whether the set has command, option or control. Shift alone only types a
/// capital letter, so it cannot make a global shortcut.
pub fn Mods::has_primary(self : Mods) -> Bool {
  self.contains(Mods::cmd() | Mods::opt() | Mods::ctrl())
}
