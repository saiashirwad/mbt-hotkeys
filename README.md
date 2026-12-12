# mbt-hotkeys

Global keyboard shortcuts for macOS apps written in MoonBit. Parse `"ctrl+cmd+n"` from a config file, show it as `⌃⌘N`, let people record a new one, and get told when it is pressed and released. It also covers what the system cannot register: a modifier key held on its own, such as right option to talk.

| Module | Package | What it does |
| --- | --- | --- |
| `saiashirwad/hotkeys` | `saiashirwad/hotkeys/Hotkeys` | Key codes, parsing, labels, recording and press logic. Native and JavaScript, no dependencies. |
| `saiashirwad/hotkeys-macos` | `saiashirwad/hotkeys-macos` | Carbon registration, the modifier key monitor and menu items. Native macOS, over `opraying/objc2`. |

## Read and show a shortcut

```mbt
let shortcut = @hotkeys.Shortcut::parse("ctrl+cmd+n")
shortcut.label() // "⌃⌘N"
shortcut.keycaps() // ["⌃", "⌘", "N"]
shortcut.format() // "ctrl+cmd+n", for the config file
shortcut.menu_key() // Some("n"), for NSMenuItem
```

`parse` needs at least one of `cmd`, `opt` or `ctrl`, and raises a `ShortcutError` that says what is wrong with the text. `Key::all()` lists the key names.

## Register it

```mbt
let registry = @hotkeys_macos.registry()
let held = registry.register(
  "note",
  shortcut,
  on_press=() => start(),
  on_release=() => stop(),
)
// held is false when another app has the shortcut.
```

Registering an id again replaces its shortcut. `registry.clear()` gives everything back. If a shortcut is given back while it is down, its release never arrives.

## Record a new one

Pass each key-down event to `@hotkeys_macos.record(event)` while a field is recording. It answers `Cancel` (Escape), `Clear` (Delete alone), `Bind(shortcut)` or `Ignore`.

## Hold a modifier key

```mbt
let watch = @hotkeys_macos.watch_modifier(
  key=() => Some(RightOption),
  on_signal=signal => {
    match signal {
      Press => start()
      Release => stop()
      Abort => cancel()
    }
  },
)
```

Left and right keys are told apart. Pressing any other key or modifier during the hold sends `Abort` instead of `Release`, so ⌥ shortcuts and accented letters keep working. macOS sends these events only to apps with Accessibility access, and only while another app is in front.

`TapHold` adds the usual push-to-talk behaviour to any key: hold to talk, or tap to stay on until the next press.

## Accelerator strings

`Shortcut::from_accelerator("CmdOrCtrl+Shift+K")` and `to_accelerator()` read and write the form used by Electron and [opraying/mbt-caps](https://github.com/opraying/mbt-caps). In that form `Delete` deletes forward and `Backspace` is the Mac's delete key, the reverse of `parse`. Keys a Mac has no code for (`Insert`, `F21` to `F24`) are refused.

[examples/caps_driver](examples/caps_driver) implements the caps `HotkeyDriver` trait over a registry. Its tests check that both libraries read every key, alias and modifier as the same Carbon codes (caps at `148114b`).

## Use it

Neither module is on the MoonBit registry. Check out this repository and list it in your `moon.work`:

```
members = [
  ".",
  "./vendor/mbt-hotkeys",
  "./vendor/mbt-hotkeys/HotkeysMacOS",
  "./vendor/mbt-objc2",
]
```

An app that needs only the pure package can leave out the last two.

Key codes name positions on a US keyboard. On another layout a shortcut is labelled with the US letter for that position.

## Test

```
moon test --target native
moon test --target js
```

Those run the pure package here. `HotkeysMacOS` and the caps example need their dependencies, so run `moon test` on them from a workspace like the one above. No test posts a key press or takes focus.

Adapted from [Sendpoint](https://github.com/saiashirwad/sendpoint) under the [MIT license](LICENSE).
