// The macOS half of mbt-hotkeys. It is a module of its own so that
// saiashirwad/hotkeys stays free of dependencies: opraying/objc2 is not on the
// MoonBit registry, so use this one from a moon.work that lists it.

name = "saiashirwad/hotkeys-macos"

version = "0.1.0"

repository = "https://github.com/saiashirwad/mbt-hotkeys"

license = "MIT"

keywords = [ "hotkeys", "shortcuts", "keyboard", "macos", "moonbit" ]

preferred_target = "native"

supported_targets = "native"

description = "Register global shortcuts and watch modifier keys on macOS"

import {
  "saiashirwad/hotkeys@0.1.0",
  "opraying/objc2@0.9.3",
}
