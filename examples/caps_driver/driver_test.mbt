///|
/// caps and hotkeys must read an accelerator as the same Carbon key and
/// modifiers, or the driver would register the wrong shortcut.

///|
test "every accelerator caps can register on a Mac reads the same here" {
  let keys = @hotkeys.Key::all().iter().filter_map(k => k.accelerator).collect()
  let aliases = [
    "spacebar", "return", "esc", "bs", "del", "pgup", "pgdn", "arrowup", "arrowdown",
    "arrowleft", "arrowright", "-", "=", "equals", "plus", "[", "]", "leftbracket",
    "rightbracket", "\\", ";", "'", "apostrophe", "`", "grave", ",", ".", "/", "KeyQ",
    "Digit7",
  ]
  let modifiers = [
    "", "CmdOrCtrl+", "CommandOrControl+", "Cmd+", "Command+", "Meta+", "Super+",
    "Win+", "Windows+", "Ctrl+", "Control+", "Alt+", "Option+", "Opt+", "Shift+",
    "Ctrl+Meta+Alt+Shift+", " shift + cmdorctrl + ",
  ]
  for key in [..keys, ..aliases] {
    for mods in modifiers {
      let text = mods + key
      let theirs = @caps_hotkeys.parse_accelerator(text)
      let ours = @hotkeys.Shortcut::from_accelerator(text)
      let (code, bits) = theirs.to_macos_carbon()
      assert_eq(ours.code, code.reinterpret_as_int())
      assert_eq(ours.mods.bits(), bits.reinterpret_as_int())
      // What we write, caps reads back as the same shortcut and writes the same.
      let written = ours.to_accelerator().unwrap()
      assert_eq(
        @caps_hotkeys.parse_accelerator(written).to_canonical_string(),
        written,
      )
    }
  }
}

///|
test "a caps host registers, triggers and releases through the driver" {
  let held : Map[String, () -> Unit] = Map([])
  let registry = @hotkeys.Registry::new(fn(shortcut, on_press, _) {
    let name = shortcut.format()
    guard !held.contains(name) else { return None }
    held[name] = on_press
    Some(() => held.remove(name))
  })
  let host = @caps_hotkeys.HotkeyHost::session(
    @caps_driver.CapsDriver::new(registry),
  )
  assert_eq(host.register("open", "cmdorctrl+shift+k"), Ok("CmdOrCtrl+Shift+K"))
  assert_eq(host.register("dup", "Cmd+Shift+K"), Err("Meta+Shift+K is taken"))
  assert_eq(
    host.register("ins", "Cmd+Insert"),
    Err("Meta+Insert: unknown key 'Insert'"),
  )
  held["shift+cmd+k"]()
  assert_eq(host.take_events(), [("open", "CmdOrCtrl+Shift+K")])
  host.unregister_all()
  assert_eq(held.length(), 0)
}
