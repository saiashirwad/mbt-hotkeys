///|
/// A modifier key used as a shortcut on its own, such as holding right option
/// to talk. Left and right are different keys. The system cannot register
/// these, so they are read from raw keyboard events.
#derive(Eq, Debug)
pub(all) enum ModifierKey {
  LeftControl
  RightControl
  LeftOption
  RightOption
  LeftShift
  RightShift
  LeftCommand
  RightCommand
}

///|
/// Each modifier key: its name, label, virtual key code, the modifier it
/// holds, and the event flag bit set only while this exact key is down
/// (`NX_DEVICE*KEYMASK`).
fn ModifierKey::spec(
  self : ModifierKey,
) -> (String, String, Int32, Mods, Int64) {
  match self {
    LeftControl => ("left_control", "Left ⌃", 59, Mods::ctrl(), 0x1L)
    RightControl => ("right_control", "Right ⌃", 62, Mods::ctrl(), 0x2000L)
    LeftOption => ("left_option", "Left ⌥", 58, Mods::opt(), 0x20L)
    RightOption => ("right_option", "Right ⌥", 61, Mods::opt(), 0x40L)
    LeftShift => ("left_shift", "Left ⇧", 56, Mods::shift(), 0x2L)
    RightShift => ("right_shift", "Right ⇧", 60, Mods::shift(), 0x4L)
    LeftCommand => ("left_command", "Left ⌘", 55, Mods::cmd(), 0x8L)
    RightCommand => ("right_command", "Right ⌘", 54, Mods::cmd(), 0x10L)
  }
}

///|
pub fn ModifierKey::all() -> Array[ModifierKey] {
  [
    LeftControl,
    RightControl,
    LeftOption,
    RightOption,
    LeftShift,
    RightShift,
    LeftCommand,
    RightCommand,
  ]
}

///|
/// Name in a config file: `"right_option"`.
pub fn ModifierKey::name(self : ModifierKey) -> String {
  self.spec().0
}

///|
/// What a keycap shows: `"Right ⌥"`.
pub fn ModifierKey::label(self : ModifierKey) -> String {
  self.spec().1
}

///|
/// Look up a modifier key by name, ignoring case and outer spaces.
pub fn ModifierKey::parse(text : StringView) -> ModifierKey? {
  let name = text.trim().to_owned().to_lower()
  ModifierKey::all().iter().find_first(key => key.name() == name)
}

///|
/// Virtual key code of the modifier (`kVK_RightOption` and so on).
pub fn ModifierKey::code(self : ModifierKey) -> Int32 {
  self.spec().2
}

///|
/// The event flag bit set only while this exact key is down.
pub fn ModifierKey::device_bit(self : ModifierKey) -> Int64 {
  self.spec().4
}

///|
/// Flags that turn a press into part of a shortcut: every other modifier, and
/// the same modifier on the other side.
fn ModifierKey::chord_bits(self : ModifierKey) -> Int64 {
  let mut bits = 0L
  for key in ModifierKey::all() {
    if key.spec().3 != self.spec().3 {
      bits = bits | key.spec().3.event_flags()
    } else if key != self {
      bits = bits | key.device_bit()
    }
  }
  bits
}

///|
/// A keyboard event, as `HoldState` reads it.
#derive(Eq, Debug)
pub(all) enum HoldInput {
  /// A modifier went down or up. `flags` are the raw `NSEvent.modifierFlags`
  /// bits, with the left/right ones.
  FlagsChanged(key_code~ : Int32, flags~ : Int64)
  /// Any other key went down.
  KeyDown
}

///|
#derive(Eq, Debug)
pub(all) enum HoldSignal {
  /// The key went down on its own.
  Press
  /// The key came up, and nothing else was pressed meanwhile.
  Release
  /// Another key or modifier joined, so this was a shortcut after all: undo
  /// what `Press` started. No `Release` follows.
  Abort
}

///|
/// Tells a modifier key held on its own from one that is part of a shortcut.
#derive(Eq, Debug)
pub struct HoldState {
  priv held : Bool
  /// This press turned out to be part of a shortcut.
  priv spoiled : Bool
}

///|
pub fn HoldState::idle() -> HoldState {
  { held: false, spoiled: false, }
}

///|
/// Read one keyboard event for `key`.
pub fn HoldState::step(
  self : HoldState,
  key : ModifierKey,
  input : HoldInput,
) -> (HoldState, HoldSignal?) {
  match input {
    FlagsChanged(key_code~, flags~) => {
      let down = (flags & key.device_bit()) != 0L
      let chord = (flags & key.chord_bits()) != 0L
      if !self.held {
        guard down && key_code == key.code() else { return (self, None) }
        (
          { held: true, spoiled: chord, },
          if chord {
            None
          } else {
            Some(Press)
          },
        )
      } else if !down {
        (HoldState::idle(), if self.spoiled { None } else { Some(Release) })
      } else if chord {
        self.spoil()
      } else {
        (self, None)
      }
    }
    KeyDown => self.spoil()
  }
}

///|
fn HoldState::spoil(self : HoldState) -> (HoldState, HoldSignal?) {
  if self.held && !self.spoiled {
    ({ ..self, spoiled: true, }, Some(Abort))
  } else {
    (self, None)
  }
}
