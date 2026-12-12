///|
/// A key that can end a shortcut.
#derive(Eq, Debug)
pub struct Key {
  /// Name in a shortcut written as text: `"n"`, `"space"`, `"f5"`.
  name : String
  /// Virtual key code, one of the `KEY_*` constants.
  code : Int32
  /// What a keycap shows: `"N"`, `"Space"`, `"↩"`.
  label : String
  /// Name in an accelerator string: `"N"`, `"Enter"`, `"BracketLeft"`. `None`
  /// for a key that accelerators cannot name.
  accelerator : String?
}

///|
/// The one table of keys. Parsing, formatting, labels and recording read it.
let key_table : ReadOnlyArray[Key] = [
  { name: "a", code: KEY_A, label: "A", accelerator: Some("A"), },
  { name: "s", code: KEY_S, label: "S", accelerator: Some("S"), },
  { name: "d", code: KEY_D, label: "D", accelerator: Some("D"), },
  { name: "f", code: KEY_F, label: "F", accelerator: Some("F"), },
  { name: "h", code: KEY_H, label: "H", accelerator: Some("H"), },
  { name: "g", code: KEY_G, label: "G", accelerator: Some("G"), },
  { name: "z", code: KEY_Z, label: "Z", accelerator: Some("Z"), },
  { name: "x", code: KEY_X, label: "X", accelerator: Some("X"), },
  { name: "c", code: KEY_C, label: "C", accelerator: Some("C"), },
  { name: "v", code: KEY_V, label: "V", accelerator: Some("V"), },
  { name: "b", code: KEY_B, label: "B", accelerator: Some("B"), },
  { name: "q", code: KEY_Q, label: "Q", accelerator: Some("Q"), },
  { name: "w", code: KEY_W, label: "W", accelerator: Some("W"), },
  { name: "e", code: KEY_E, label: "E", accelerator: Some("E"), },
  { name: "r", code: KEY_R, label: "R", accelerator: Some("R"), },
  { name: "y", code: KEY_Y, label: "Y", accelerator: Some("Y"), },
  { name: "t", code: KEY_T, label: "T", accelerator: Some("T"), },
  { name: "1", code: KEY_1, label: "1", accelerator: Some("1"), },
  { name: "2", code: KEY_2, label: "2", accelerator: Some("2"), },
  { name: "3", code: KEY_3, label: "3", accelerator: Some("3"), },
  { name: "4", code: KEY_4, label: "4", accelerator: Some("4"), },
  { name: "6", code: KEY_6, label: "6", accelerator: Some("6"), },
  { name: "5", code: KEY_5, label: "5", accelerator: Some("5"), },
  { name: "=", code: KEY_EQUAL, label: "=", accelerator: Some("Equal"), },
  { name: "9", code: KEY_9, label: "9", accelerator: Some("9"), },
  { name: "7", code: KEY_7, label: "7", accelerator: Some("7"), },
  { name: "-", code: KEY_MINUS, label: "-", accelerator: Some("Minus"), },
  { name: "8", code: KEY_8, label: "8", accelerator: Some("8"), },
  { name: "0", code: KEY_0, label: "0", accelerator: Some("0"), },
  {
    name: "]",
    code: KEY_RIGHT_BRACKET,
    label: "]",
    accelerator: Some("BracketRight"),
  },
  { name: "o", code: KEY_O, label: "O", accelerator: Some("O"), },
  { name: "u", code: KEY_U, label: "U", accelerator: Some("U"), },
  {
    name: "[",
    code: KEY_LEFT_BRACKET,
    label: "[",
    accelerator: Some("BracketLeft"),
  },
  { name: "i", code: KEY_I, label: "I", accelerator: Some("I"), },
  { name: "p", code: KEY_P, label: "P", accelerator: Some("P"), },
  {
    name: "return",
    code: KEY_RETURN,
    label: "↩",
    accelerator: Some("Enter"),
  },
  { name: "l", code: KEY_L, label: "L", accelerator: Some("L"), },
  { name: "j", code: KEY_J, label: "J", accelerator: Some("J"), },
  { name: "'", code: KEY_QUOTE, label: "'", accelerator: Some("Quote"), },
  { name: "k", code: KEY_K, label: "K", accelerator: Some("K"), },
  {
    name: ";",
    code: KEY_SEMICOLON,
    label: ";",
    accelerator: Some("Semicolon"),
  },
  {
    name: "\\",
    code: KEY_BACKSLASH,
    label: "\\",
    accelerator: Some("Backslash"),
  },
  { name: ",", code: KEY_COMMA, label: ",", accelerator: Some("Comma"), },
  { name: "/", code: KEY_SLASH, label: "/", accelerator: Some("Slash"), },
  { name: "n", code: KEY_N, label: "N", accelerator: Some("N"), },
  { name: "m", code: KEY_M, label: "M", accelerator: Some("M"), },
  { name: ".", code: KEY_PERIOD, label: ".", accelerator: Some("Period"), },
  { name: "tab", code: KEY_TAB, label: "⇥", accelerator: Some("Tab"), },
  {
    name: "space",
    code: KEY_SPACE,
    label: "Space",
    accelerator: Some("Space"),
  },
  { name: "`", code: KEY_GRAVE, label: "`", accelerator: Some("Backquote"), },
  {
    name: "delete",
    code: KEY_DELETE,
    label: "⌫",
    accelerator: Some("Backspace"),
  },
  {
    name: "escape",
    code: KEY_ESCAPE,
    label: "⎋",
    accelerator: Some("Escape"),
  },
  {
    name: "keypad_enter",
    code: KEY_KEYPAD_ENTER,
    label: "⌤",
    accelerator: None,
  },
  { name: "home", code: KEY_HOME, label: "↖", accelerator: Some("Home"), },
  {
    name: "page_up",
    code: KEY_PAGE_UP,
    label: "⇞",
    accelerator: Some("PageUp"),
  },
  {
    name: "forward_delete",
    code: KEY_FORWARD_DELETE,
    label: "⌦",
    accelerator: Some("Delete"),
  },
  { name: "end", code: KEY_END, label: "↘", accelerator: Some("End"), },
  {
    name: "page_down",
    code: KEY_PAGE_DOWN,
    label: "⇟",
    accelerator: Some("PageDown"),
  },
  { name: "f1", code: KEY_F1, label: "F1", accelerator: Some("F1"), },
  { name: "f2", code: KEY_F2, label: "F2", accelerator: Some("F2"), },
  { name: "f3", code: KEY_F3, label: "F3", accelerator: Some("F3"), },
  { name: "f4", code: KEY_F4, label: "F4", accelerator: Some("F4"), },
  { name: "f5", code: KEY_F5, label: "F5", accelerator: Some("F5"), },
  { name: "f6", code: KEY_F6, label: "F6", accelerator: Some("F6"), },
  { name: "f7", code: KEY_F7, label: "F7", accelerator: Some("F7"), },
  { name: "f8", code: KEY_F8, label: "F8", accelerator: Some("F8"), },
  { name: "f9", code: KEY_F9, label: "F9", accelerator: Some("F9"), },
  { name: "f10", code: KEY_F10, label: "F10", accelerator: Some("F10"), },
  { name: "f11", code: KEY_F11, label: "F11", accelerator: Some("F11"), },
  { name: "f12", code: KEY_F12, label: "F12", accelerator: Some("F12"), },
  { name: "f13", code: KEY_F13, label: "F13", accelerator: Some("F13"), },
  { name: "f14", code: KEY_F14, label: "F14", accelerator: Some("F14"), },
  { name: "f15", code: KEY_F15, label: "F15", accelerator: Some("F15"), },
  { name: "f16", code: KEY_F16, label: "F16", accelerator: Some("F16"), },
  { name: "f17", code: KEY_F17, label: "F17", accelerator: Some("F17"), },
  { name: "f18", code: KEY_F18, label: "F18", accelerator: Some("F18"), },
  { name: "f19", code: KEY_F19, label: "F19", accelerator: Some("F19"), },
  { name: "f20", code: KEY_F20, label: "F20", accelerator: Some("F20"), },
  { name: "left", code: KEY_LEFT, label: "←", accelerator: Some("Left"), },
  { name: "right", code: KEY_RIGHT, label: "→", accelerator: Some("Right"), },
  { name: "down", code: KEY_DOWN, label: "↓", accelerator: Some("Down"), },
  { name: "up", code: KEY_UP, label: "↑", accelerator: Some("Up"), },
]

///|
pub fn Key::all() -> ReadOnlyArray[Key] {
  key_table
}

///|
/// Look up a key by its lowercase name.
pub fn Key::from_name(name : StringView) -> Key? {
  key_table.iter().find_first(key => key.name[:] == name)
}

///|
/// Look up a key by its virtual key code.
pub fn Key::from_code(code : Int32) -> Key? {
  key_table.iter().find_first(key => key.code == code)
}
