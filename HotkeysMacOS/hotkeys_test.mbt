///|
/// These register shortcuts for a moment and build events in memory. Nothing
/// is posted to the system, so no test presses a key or takes focus.

///|
/// A shortcut no app uses.
fn rare(key : String) -> @hotkeys.Shortcut {
  try! @hotkeys.Shortcut::parse("ctrl+opt+shift+cmd+\{key}")
}

///|
/// A keyboard event that is never posted.
fn event(
  type_ : @CoreGraphics.CGEventType,
  code : Int32,
  flags : Int64,
) -> @AppKit.NSEvent raise {
  let event = @CoreGraphics.cg_event_create_keyboard_event(
    None,
    code.to_uint16(),
    true,
  ).unwrap()
  event.with_raw(raw => {
    @CoreGraphics.cg_event_set_type(Some(raw), type_)
    @CoreGraphics.cg_event_set_flags(
      Some(raw),
      @Objc2Runtime.Bitflags::from_bits(flags),
    )
    @AppKit.NSEvent::event_with_cg_event(raw).unwrap()
  })
}

///|
test "the system holds a shortcut until it is given back" {
  ignore(@AppKit.ns_app())
  let registry = @hotkeys_macos.registry()
  let press = () => ()
  assert_true(registry.register("a", rare("f19"), on_press=press))
  // Carbon refuses a second registration from the same app.
  assert_false(registry.register("b", rare("f19"), on_press=press))
  assert_true(
    registry.register("a", rare("f19"), on_press=press, on_release=press),
  )
  assert_true(registry.register("a", rare("f18"), on_press=press))
  assert_true(registry.register("b", rare("f19"), on_press=press))
  registry.clear()
  assert_true(registry.register("c", rare("f18"), on_press=press))
  assert_true(registry.unregister("c"))
  assert_false(registry.unregister("c"))
}

///|
test "events become recordings" {
  let down = @CoreGraphics.CGEventType::key_down()
  let cmd = @hotkeys.Mods::cmd().event_flags()
  assert_eq(
    @hotkeys_macos.record(event(down, @hotkeys.KEY_N, cmd | 0x8L)),
    Bind(try! @hotkeys.Shortcut::parse("cmd+n")),
  )
  assert_eq(@hotkeys_macos.record(event(down, @hotkeys.KEY_DELETE, 0L)), Clear)
  assert_eq(@hotkeys_macos.record(event(down, @hotkeys.KEY_ESCAPE, 0L)), Cancel)
  assert_eq(@hotkeys_macos.record(event(down, @hotkeys.KEY_N, 0L)), Ignore)
}

///|
test "events keep the left/right bits that tell modifier keys apart" {
  let flags = (1L << 19) | 0x40L
  let press = @hotkeys_macos.hold_input(
    event(@CoreGraphics.CGEventType::flags_changed(), 61, flags),
  )
  assert_eq(press, FlagsChanged(key_code=61, flags~))
  assert_eq(
    @hotkeys_macos.hold_input(
      event(@CoreGraphics.CGEventType::key_down(), @hotkeys.KEY_A, flags),
    ),
    KeyDown,
  )
  let idle = @hotkeys.HoldState::idle()
  assert_eq(idle.step(RightOption, press).1, Some(Press))
  assert_eq(idle.step(LeftOption, press).1, None)
}

///|
test "a watch can be stopped twice" {
  ignore(@AppKit.ns_app())
  let watch = @hotkeys_macos.watch_modifier(key=() => Some(RightOption), on_signal=_ => {
    ()
  })
  watch.stop()
  watch.stop()
}

///|
test "menu items show printed keys with their modifiers" {
  let item = @AppKit.NSMenuItem::alloc().init_with_title(
    "Paste",
    action=None,
    key_equivalent="",
  )
  @hotkeys_macos.set_menu_shortcut(
    item,
    try! @hotkeys.Shortcut::parse("cmd+return"),
  )
  assert_eq(item.key_equivalent(), "")
  @hotkeys_macos.set_menu_shortcut(
    item,
    try! @hotkeys.Shortcut::parse("ctrl+cmd+v"),
  )
  assert_eq(item.key_equivalent(), "v")
  assert_true(
    item.key_equivalent_modifier_mask() ==
    (
      @AppKit.NSEventModifierFlags::command() |
      @AppKit.NSEventModifierFlags::control()
    ),
  )
}
