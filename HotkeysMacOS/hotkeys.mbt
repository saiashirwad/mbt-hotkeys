///|
/// The system side of `saiashirwad/hotkeys/Hotkeys`: Carbon registration,
/// keyboard events and menu items. Call everything on the main thread.

///|
/// A registry over Carbon's `RegisterEventHotKey`. Shortcuts work in every app
/// and need no permission. Handlers run inside the event callback, so queue
/// slow work for later.
pub fn registry() -> @hotkeys.Registry {
  @hotkeys.Registry::new(fn(shortcut, on_press, on_release) {
    @AppKit.GlobalHotKey::register(
      shortcut.code.reinterpret_as_uint(),
      shortcut.mods.bits().reinterpret_as_uint(),
      on_press,
      on_release?,
    ).map(hotkey => () => hotkey.unregister())
  })
}

///|
/// What a key-down event means to a field that is recording a shortcut.
pub fn record(event : @AppKit.NSEvent) -> @hotkeys.Recorded {
  @hotkeys.record(
    event.key_code().to_int(),
    @hotkeys.Mods::from_event_flags(event.modifier_flags().bits()),
  )
}

///|
/// Read a key-down or flags-changed event for `@hotkeys.HoldState`.
pub fn hold_input(event : @AppKit.NSEvent) -> @hotkeys.HoldInput {
  if event.type_() == @AppKit.NSEventType::flags_changed() {
    FlagsChanged(
      key_code=event.key_code().to_int(),
      flags=event.modifier_flags().bits(),
    )
  } else {
    KeyDown
  }
}

///|
/// A running `watch_modifier`.
pub struct ModifierWatch {
  priv mut monitor : @Foundation.NSObject?
}

///|
/// Report when a modifier key is held on its own in another app. `key` is read
/// on every event, so the watched key can change, or be `None`, at any time.
/// macOS sends these events only to apps with Accessibility access, and never
/// those of the app itself. The watch runs until `stop`.
pub fn watch_modifier(
  key~ : () -> @hotkeys.ModifierKey?,
  on_signal~ : (@hotkeys.HoldSignal) -> Unit,
) -> ModifierWatch {
  let state = Ref(@hotkeys.HoldState::idle())
  let monitor = @AppKit.NSEvent::add_global_monitor_for_events_matching_mask(
    @AppKit.NSEventMask::flags_changed() | @AppKit.NSEventMask::key_down(),
    handler=fn(event) {
      guard key() is Some(key) else {
        state.val = @hotkeys.HoldState::idle()
        return
      }
      let (next, signal) = state.val.step(key, hold_input(event))
      state.val = next
      if signal is Some(signal) {
        on_signal(signal)
      }
    },
  )
  { monitor, }
}

///|
/// Stop watching. Safe to call twice.
pub fn ModifierWatch::stop(self : ModifierWatch) -> Unit {
  if self.monitor is Some(monitor) {
    @AppKit.NSEvent::remove_monitor(monitor)
    self.monitor = None
  }
}

///|
/// Show `shortcut` next to a menu item. Leaves the item alone when the key has
/// no printed character (see `Shortcut::menu_key`).
pub fn set_menu_shortcut(
  item : @AppKit.NSMenuItem,
  shortcut : @hotkeys.Shortcut,
) -> Unit {
  guard shortcut.menu_key() is Some(key) else { return }
  item.set_key_equivalent(key)
  item.set_key_equivalent_modifier_mask(
    @Objc2Runtime.Bitflags::from_bits(shortcut.mods.event_flags()),
  )
}
