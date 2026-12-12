///|
/// A key that works both ways: hold it and the action lasts until it comes
/// up, or tap it and the action stays on until the next press. This is the
/// state while the action is on; pressing the key starts it as `Held`.
#derive(Eq, Debug)
pub(all) enum TapHold {
  /// The key is still down from the press that started the action.
  Held(since_ms~ : Int64)
  /// A tap left the action on.
  Latched
}

///|
/// What happened to the key.
#derive(Eq, Debug)
pub(all) enum TapHoldInput {
  Down
  Up(now_ms~ : Int64)
  /// The press was part of another shortcut (`HoldSignal::Abort`).
  Abort
}

///|
#derive(Eq, Debug)
pub(all) enum TapHoldAction {
  /// Nothing changes.
  Continue
  /// It was a tap: the state is now `Latched`.
  Latch
  /// Finish the action.
  Stop
  /// Drop the action as if it never started.
  Discard
}

///|
/// Read one key event. A press that lasted `hold_ms` or longer is a hold.
pub fn TapHold::step(
  self : TapHold,
  input : TapHoldInput,
  hold_ms~ : Int64,
) -> TapHoldAction {
  match (self, input) {
    (Held(since_ms~), Up(now_ms~)) =>
      if now_ms - since_ms >= hold_ms {
        Stop
      } else {
        Latch
      }
    (Held(_), Abort) => Discard
    (Latched, Down) => Stop
    _ => Continue
  }
}
