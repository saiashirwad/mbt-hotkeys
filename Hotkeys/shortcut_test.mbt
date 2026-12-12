///|
/// Keys, modifiers, and the text forms of a shortcut.

///|
fn shortcut(text : String) -> @Hotkeys.Shortcut {
  try! @Hotkeys.Shortcut::parse(text)
}

///|
test "parse reads names and glyphs in any order and case" {
  let inputs = [
    "ctrl+cmd+n", "CMD+E", "  cmd+e ", "cmd+ctrl+n", "opt+shift+space", "⌘+⌥+return",
    "command+option+control+f5", "alt+`", "cmd+forward_delete", "shift+a", "a", "",
    "  ", "+", "cmd+", "+n", "ctrl+unknown", "bogus+n", "cmd +n",
  ]
  let results = inputs.map(fn(s) {
    try @Hotkeys.Shortcut::parse(s) catch {
      err => "\{s} => Err(\{err})"
    } noraise {
      sc => "\{s} => \{sc.label()} (\{sc.format()})"
    }
  })
  inspect(
    results.join("\n"),
    content=(
      #|ctrl+cmd+n => ⌃⌘N (ctrl+cmd+n)
      #|CMD+E => ⌘E (cmd+e)
      #|  cmd+e  => ⌘E (cmd+e)
      #|cmd+ctrl+n => ⌃⌘N (ctrl+cmd+n)
      #|opt+shift+space => ⌥⇧Space (opt+shift+space)
      #|⌘+⌥+return => ⌥⌘↩ (opt+cmd+return)
      #|command+option+control+f5 => ⌃⌥⌘F5 (ctrl+opt+cmd+f5)
      #|alt+` => ⌥` (opt+`)
      #|cmd+forward_delete => ⌘⌦ (cmd+forward_delete)
      #|shift+a => Err(shortcut requires cmd, opt, or ctrl)
      #|a => Err(shortcut requires cmd, opt, or ctrl)
      #| => Err(empty shortcut)
      #|   => Err(empty shortcut)
      #|+ => Err(unknown key '')
      #|cmd+ => Err(unknown key '')
      #|+n => Err(unknown modifier '')
      #|ctrl+unknown => Err(unknown key 'unknown')
      #|bogus+n => Err(unknown modifier 'bogus')
      #|cmd +n => Err(unknown modifier 'cmd ')
    ),
  )
}

///|
test "each key is named, coded and labelled once" {
  let keys = @Hotkeys.Key::all()
  for i, key in keys {
    assert_eq(@Hotkeys.Key::from_name(key.name), Some(key))
    assert_eq(@Hotkeys.Key::from_code(key.code), Some(key))
    assert_eq(key.name, key.name.to_lower())
    for j, other in keys {
      if i != j {
        assert_true(key.label != other.label)
        assert_true(
          key.accelerator is None || key.accelerator != other.accelerator,
        )
      }
    }
  }
  assert_true(@Hotkeys.Key::from_code(0x7F) is None)
  assert_true(@Hotkeys.Key::from_name("N") is None)
}

///|
/// Every combination of the four modifiers.
fn every_mods() -> Array[@Hotkeys.Mods] {
  Array::makei(16, i => {
    let mut mods = @Hotkeys.Mods::empty()
    let all = [
      @Hotkeys.Mods::cmd(),
      @Hotkeys.Mods::shift(),
      @Hotkeys.Mods::opt(),
      @Hotkeys.Mods::ctrl(),
    ]
    for bit, m in all {
      if (i & (1 << bit)) != 0 {
        mods = mods | m
      }
    }
    mods
  })
}

///|
test "format and parse, and both accelerator directions, round-trip every shortcut" {
  for key in @Hotkeys.Key::all() {
    for mods in every_mods() {
      let sc : @Hotkeys.Shortcut = { code: key.code, mods, }
      if mods.has_primary() {
        assert_eq(@Hotkeys.Shortcut::parse(sc.format()), sc)
      }
      match sc.to_accelerator() {
        Some(text) => assert_eq(@Hotkeys.Shortcut::from_accelerator(text), sc)
        None => assert_eq(key.name, "keypad_enter")
      }
      assert_eq(sc.keycaps().join(""), sc.label())
    }
  }
}

///|
test "modifier bits convert to Carbon and event flags and back" {
  for mods in every_mods() {
    assert_eq(@Hotkeys.Mods::from_bits(mods.bits()), mods)
    assert_eq(@Hotkeys.Mods::from_event_flags(mods.event_flags()), mods)
  }
  // kVK modifier masks and NSEventModifierFlags values.
  assert_eq(@Hotkeys.Mods::cmd().bits(), 256)
  assert_eq(@Hotkeys.Mods::shift().bits(), 512)
  assert_eq(@Hotkeys.Mods::opt().bits(), 2048)
  assert_eq(@Hotkeys.Mods::ctrl().bits(), 4096)
  assert_eq(@Hotkeys.Mods::shift().event_flags(), 0x20000L)
  assert_eq(@Hotkeys.Mods::ctrl().event_flags(), 0x40000L)
  assert_eq(@Hotkeys.Mods::opt().event_flags(), 0x80000L)
  assert_eq(@Hotkeys.Mods::cmd().event_flags(), 0x100000L)
  // Caps Lock, fn, the keypad bit and the left/right bits are dropped.
  let noise = 0x10000L | 0x800000L | 0x200000L | 0x40L
  assert_eq(@Hotkeys.Mods::from_event_flags(noise), @Hotkeys.Mods::empty())
  assert_eq(@Hotkeys.Mods::from_bits(0x400), @Hotkeys.Mods::empty())
}

///|
test "keycaps follow the order macOS writes modifiers in" {
  debug_inspect(
    shortcut("cmd+shift+opt+ctrl+return").keycaps(),
    content=(
      #|["⌃", "⌥", "⇧", "⌘", "↩"]
    ),
  )
}

///|
test "only printed keys have a menu key equivalent" {
  assert_eq(shortcut("ctrl+cmd+v").menu_key(), Some("v"))
  assert_eq(shortcut("cmd+`").menu_key(), Some("`"))
  assert_eq(shortcut("cmd+\\").menu_key(), Some("\\"))
  assert_eq(shortcut("cmd+return").menu_key(), None)
  assert_eq(shortcut("cmd+f5").menu_key(), None)
  assert_eq(
    ({ code: 0x7F, mods: @Hotkeys.Mods::cmd(), } : @Hotkeys.Shortcut).menu_key(),
    None,
  )
}

///|
test "recording: escape cancels, delete alone clears, shift alone waits" {
  let none = @Hotkeys.Mods::empty()
  let cmd = @Hotkeys.Mods::cmd()
  let shift = @Hotkeys.Mods::shift()
  assert_eq(@Hotkeys.record(@Hotkeys.KEY_ESCAPE, none), Cancel)
  assert_eq(@Hotkeys.record(@Hotkeys.KEY_ESCAPE, cmd), Cancel)
  assert_eq(@Hotkeys.record(@Hotkeys.KEY_DELETE, none), Clear)
  assert_eq(@Hotkeys.record(@Hotkeys.KEY_DELETE, shift), Ignore)
  assert_eq(
    @Hotkeys.record(@Hotkeys.KEY_DELETE, cmd),
    Bind(shortcut("cmd+delete")),
  )
  assert_eq(@Hotkeys.record(@Hotkeys.KEY_N, none), Ignore)
  assert_eq(@Hotkeys.record(@Hotkeys.KEY_N, shift), Ignore)
  assert_eq(
    @Hotkeys.record(@Hotkeys.KEY_N, cmd | shift),
    Bind(shortcut("shift+cmd+n")),
  )
  assert_eq(@Hotkeys.record(0x7F, cmd), Ignore)
}

///|
test "accelerators read caps aliases" {
  let cases = [
    ("cmdorctrl+shift+k", "Meta+Shift+K"),
    ("  Super + Opt + Space  ", "Meta+Alt+Space"),
    ("Control+Option+1", "Ctrl+Alt+1"),
    ("Meta+F12", "Meta+F12"),
    ("Ctrl+F20", "Ctrl+F20"),
    ("K+Ctrl", "Ctrl+K"),
    ("Shift+Tab", "Shift+Tab"),
    ("ArrowUp", "Up"),
    ("Return", "Enter"),
    ("Esc", "Escape"),
    ("Cmd+Plus", "Meta+Equal"),
    ("Ctrl+[", "Ctrl+BracketLeft"),
    ("Alt+/", "Alt+Slash"),
    ("KeyA", "A"),
    ("Digit9", "9"),
  ]
  for c in cases {
    assert_eq(
      @Hotkeys.Shortcut::from_accelerator(c.0).to_accelerator(),
      Some(c.1),
    )
  }
  // The two delete keys swap names between the formats.
  inspect(
    @Hotkeys.Shortcut::from_accelerator("Cmd+Backspace").format(),
    content="cmd+delete",
  )
  inspect(
    @Hotkeys.Shortcut::from_accelerator("Cmd+Delete").format(),
    content="cmd+forward_delete",
  )
}

///|
test "bad accelerators say why" {
  let inputs = [
    "", "   ", "Ctrl", "CmdOrCtrl+Shift", "Ctrl+A+B", "Ctrl+Control+A", "Meta+Cmd+K",
    "Ctrl++K", "+K", "K+", "Ctrl+F0", "Ctrl+F21", "Ctrl+Insert", "Key1", "DigitA",
    "Ctrl+BogusKey",
  ]
  let results = inputs.map(fn(s) {
    try @Hotkeys.Shortcut::from_accelerator(s) catch {
      err => "\{s} => \{err}"
    } noraise {
      _ => "\{s} => read"
    }
  })
  inspect(
    results.join("\n"),
    content=(
      #| => empty shortcut
      #|    => empty shortcut
      #|Ctrl => shortcut has no key
      #|CmdOrCtrl+Shift => shortcut has no key
      #|Ctrl+A+B => shortcut has more than one key
      #|Ctrl+Control+A => modifier 'Ctrl' is repeated
      #|Meta+Cmd+K => modifier 'Meta' is repeated
      #|Ctrl++K => unknown key ''
      #|+K => unknown key ''
      #|K+ => unknown key ''
      #|Ctrl+F0 => unknown key 'F0'
      #|Ctrl+F21 => unknown key 'F21'
      #|Ctrl+Insert => unknown key 'Insert'
      #|Key1 => unknown key 'Key1'
      #|DigitA => unknown key 'DigitA'
      #|Ctrl+BogusKey => unknown key 'BogusKey'
    ),
  )
}
