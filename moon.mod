// Keyboard shortcuts: keys, parsing, labels, recording and press logic. No
// dependencies. The macOS half is its own module in HotkeysMacOS/, because it
// needs opraying/objc2, which is not on the MoonBit registry.

name = "saiashirwad/hotkeys"

version = "0.1.0"

repository = "https://github.com/saiashirwad/mbt-hotkeys"

readme = "README.md"

license = "MIT"

keywords = [ "hotkeys", "shortcuts", "keyboard", "macos", "moonbit" ]

preferred_target = "native"

supported_targets = "native+js"

description = "Global keyboard shortcuts for macOS apps: parsing, labels, recording, and modifier keys held on their own"
