///|
/// Asks the system for one shortcut and returns how to give it back, or `None`
/// when the system refuses. `@hotkeys_macos.registry` supplies the real one;
/// tests supply a fake.
pub type Register = (Shortcut, () -> Unit, (() -> Unit)?) -> (() -> Unit)?

///|
/// The global shortcuts an app holds, each under an id the app picks.
pub struct Registry {
  priv add : Register
  priv held : Map[String, () -> Unit]
}

///|
pub fn Registry::new(add : Register) -> Registry {
  { add, held: Map([]), }
}

///|
/// Hold `shortcut` under `id`, replacing what `id` held before. Returns `false`
/// when the system refuses, usually because the shortcut is taken; `id` then
/// holds nothing.
pub fn Registry::register(
  self : Registry,
  id : String,
  shortcut : Shortcut,
  on_press~ : () -> Unit,
  on_release? : () -> Unit,
) -> Bool {
  ignore(self.unregister(id))
  guard (self.add)(shortcut, on_press, on_release) is Some(remove) else {
    return false
  }
  self.held[id] = remove
  true
}

///|
/// Give back the shortcut held under `id`. Returns whether there was one.
pub fn Registry::unregister(self : Registry, id : String) -> Bool {
  guard self.held.get(id) is Some(remove) else { return false }
  self.held.remove(id)
  remove()
  true
}

///|
/// Give back every shortcut.
pub fn Registry::clear(self : Registry) -> Unit {
  for id in self.held.keys().collect() {
    ignore(self.unregister(id))
  }
}
