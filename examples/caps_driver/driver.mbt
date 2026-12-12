///|
/// A caps `HotkeyDriver` over a hotkeys registry. Give it
/// `@hotkeys_macos.registry()` on macOS. caps reports presses only.
pub struct CapsDriver(@hotkeys.Registry)

///|
pub fn CapsDriver::new(registry : @hotkeys.Registry) -> CapsDriver {
  CapsDriver(registry)
}

///|
pub impl @caps_hotkeys.HotkeyDriver for CapsDriver with fn is_supported(_) {
  true
}

///|
pub impl @caps_hotkeys.HotkeyDriver for CapsDriver with fn register(
  self,
  id,
  accelerator,
  on_trigger,
) {
  let text = accelerator.to_canonical_string()
  let shortcut = @hotkeys.Shortcut::from_accelerator(text) catch {
    err => return Err("\{text}: \{err}")
  }
  if self.0.register(id, shortcut, on_press=on_trigger) {
    Ok(())
  } else {
    Err("\{text} is taken")
  }
}

///|
pub impl @caps_hotkeys.HotkeyDriver for CapsDriver with fn unregister(self, id) {
  ignore(self.0.unregister(id))
}

///|
pub impl @caps_hotkeys.HotkeyDriver for CapsDriver with fn unregister_all(self) {
  self.0.clear()
}
