///|
/// Press logic: modifier keys held alone, tap or hold, and the registry.

///|
fn feed(
  key : @Hotkeys.ModifierKey,
  inputs : Array[@Hotkeys.HoldInput],
) -> Array[@Hotkeys.HoldSignal] {
  let mut state = @Hotkeys.HoldState::idle()
  let signals : Array[@Hotkeys.HoldSignal] = []
  for input in inputs {
    let (next, signal) = state.step(key, input)
    state = next
    if signal is Some(s) {
      signals.push(s)
    }
  }
  signals
}

///|
/// The flags macOS reports while exactly `keys` are down.
fn down(keys : Array[@Hotkeys.ModifierKey]) -> Int64 {
  let mut flags = 0L
  for key in keys {
    flags = flags |
      key.device_bit() |
      (match key {
        LeftControl | RightControl => 1L << 18
        LeftOption | RightOption => 1L << 19
        LeftShift | RightShift => 1L << 17
        LeftCommand | RightCommand => 1L << 20
      })
  }
  flags
}

///|
/// `key` changed, leaving exactly `held` down.
fn change(
  key : @Hotkeys.ModifierKey,
  held : Array[@Hotkeys.ModifierKey],
) -> @Hotkeys.HoldInput {
  FlagsChanged(key_code=key.code(), flags=down(held))
}

///|
test "modifier names round-trip and labels name the side" {
  for key in @Hotkeys.ModifierKey::all() {
    assert_eq(@Hotkeys.ModifierKey::parse(key.name()), Some(key))
  }
  assert_eq(
    @Hotkeys.ModifierKey::parse("  Right_Option "),
    Some(@Hotkeys.RightOption),
  )
  assert_eq(@Hotkeys.ModifierKey::parse("option"), None)
  assert_eq(@Hotkeys.ModifierKey::parse(""), None)
  assert_eq(
    @Hotkeys.ModifierKey::all().map(k => k.label()).join(", "),
    "Left ⌃, Right ⌃, Left ⌥, Right ⌥, Left ⇧, Right ⇧, Left ⌘, Right ⌘",
  )
}

///|
test "modifier codes and device bits match the macOS headers" {
  // kVK_* from HIToolbox/Events.h, NX_DEVICE*KEYMASK from IOLLEvent.h.
  let want : Array[(@Hotkeys.ModifierKey, Int32, Int64)] = [
    (LeftControl, 0x3B, 0x1L),
    (RightControl, 0x3E, 0x2000L),
    (LeftOption, 0x3A, 0x20L),
    (RightOption, 0x3D, 0x40L),
    (LeftShift, 0x38, 0x2L),
    (RightShift, 0x3C, 0x4L),
    (LeftCommand, 0x37, 0x8L),
    (RightCommand, 0x36, 0x10L),
  ]
  for w in want {
    assert_eq(w.0.code(), w.1)
    assert_eq(w.0.device_bit(), w.2)
  }
}

///|
test "every modifier presses and releases alone, and no other key does it" {
  for key in @Hotkeys.ModifierKey::all() {
    assert_eq(feed(key, [change(key, [key]), change(key, [])]), [Press, Release])
    for other in @Hotkeys.ModifierKey::all() {
      if other != key {
        assert_eq(feed(key, [change(other, [other]), change(other, [])]), [])
      }
    }
  }
}

///|
test "any second modifier makes the press a shortcut, whichever comes first" {
  for key in @Hotkeys.ModifierKey::all() {
    for other in @Hotkeys.ModifierKey::all() {
      if other != key {
        // Joins the press: aborted once, and the release says nothing.
        assert_eq(
          feed(key, [
            change(key, [key]),
            change(other, [key, other]),
            change(other, [key]),
            change(key, []),
          ]),
          [Press, Abort],
        )
        // Was already down: never starts.
        assert_eq(
          feed(key, [
            change(other, [other]),
            change(key, [other, key]),
            change(other, [key]),
            change(key, []),
          ]),
          [],
        )
        // `key` comes up first, with the other still down.
        assert_eq(
          feed(key, [
            change(key, [key]),
            change(other, [key, other]),
            change(key, [other]),
          ]),
          [Press, Abort],
        )
      }
    }
  }
}

///|
test "a typed key aborts the press once, and the next press is clean" {
  assert_eq(
    feed(RightOption, [
      change(RightOption, [RightOption]),
      KeyDown,
      KeyDown,
      change(RightOption, []),
      change(RightOption, [RightOption]),
      change(RightOption, []),
    ]),
    [Press, Abort, Press, Release],
  )
  assert_eq(feed(RightOption, [KeyDown, KeyDown]), [])
}

///|
test "caps lock does not spoil a press" {
  let caps = 1L << 16
  assert_eq(
    feed(RightOption, [
      FlagsChanged(key_code=61, flags=down([RightOption]) | caps),
      FlagsChanged(key_code=61, flags=caps),
    ]),
    [Press, Release],
  )
}

///|
test "tap latches, hold stops on release, abort discards only a held press" {
  let held = @Hotkeys.Held(since_ms=1000L)
  let step = (s : @Hotkeys.TapHold, i) => s.step(i, hold_ms=250L)
  assert_eq(step(held, Up(now_ms=1249L)), Latch)
  assert_eq(step(held, Up(now_ms=1250L)), Stop)
  assert_eq(step(held, Down), Continue)
  assert_eq(step(held, Abort), Discard)
  assert_eq(step(Latched, Down), Stop)
  assert_eq(step(Latched, Up(now_ms=9000L)), Continue)
  assert_eq(step(Latched, Abort), Continue)
}

///|
/// A system that refuses `taken` and lets the test press what is registered.
priv struct FakeSystem {
  held : Map[String, (() -> Unit, (() -> Unit)?)]
  log : Array[String]
}

///|
fn FakeSystem::registry(self : FakeSystem, taken : String) -> @Hotkeys.Registry {
  @Hotkeys.Registry::new(fn(shortcut, on_press, on_release) {
    let name = shortcut.format()
    // Like Carbon, refuse a shortcut this app already holds.
    guard name != taken && !self.held.contains(name) else { return None }
    self.log.push("+\{name}")
    self.held[name] = (on_press, on_release)
    Some(fn() {
      self.log.push("-\{name}")
      self.held.remove(name)
    })
  })
}

///|
fn FakeSystem::tap(self : FakeSystem, name : String) -> Unit {
  if self.held.get(name) is Some((press, release)) {
    press()
    if release is Some(f) {
      f()
    }
  }
}

///|
test "the registry delivers press and release, and replaces by id" {
  let system : FakeSystem = { held: Map([]), log: [], }
  let registry = system.registry("cmd+x")
  let events : Array[String] = []
  let hold = fn(id : String, text : String) {
    registry.register(
      id,
      shortcut(text),
      on_press=() => events.push("\{id} down"),
      on_release=() => events.push("\{id} up"),
    )
  }
  assert_true(hold("note", "cmd+n"))
  assert_true(
    registry.register("press-only", shortcut("cmd+p"), on_press=() => {
      events.push("press-only")
    }),
  )
  system.tap("cmd+n")
  system.tap("cmd+p")
  assert_eq(events, ["note down", "note up", "press-only"])

  // Replacing gives the old shortcut back first, so an id may keep its own.
  assert_true(hold("note", "cmd+n"))
  assert_true(hold("note", "cmd+m"))
  // Refused: another app has it, or another id does.
  assert_false(hold("other", "cmd+x"))
  assert_false(hold("other", "cmd+m"))
  // A refused replacement leaves the id empty.
  assert_false(hold("note", "cmd+x"))
  assert_false(registry.unregister("note"))
  assert_true(registry.unregister("press-only"))
  assert_eq(system.log, [
    "+cmd+n", "+cmd+p", "-cmd+n", "+cmd+n", "-cmd+n", "+cmd+m", "-cmd+m", "-cmd+p",
  ])
}

///|
test "clear gives everything back and the registry can be used again" {
  let system : FakeSystem = { held: Map([]), log: [], }
  let registry = system.registry("")
  for i, text in ["cmd+a", "cmd+b", "cmd+c"] {
    assert_true(registry.register("\{i}", shortcut(text), on_press=() => ()))
  }
  registry.clear()
  registry.clear()
  assert_eq(system.held.length(), 0)
  assert_true(registry.register("0", shortcut("cmd+c"), on_press=() => ()))
}
