///|
/// Issue a `HostEffect` command asking the native host to update the window title.
pub fn[Msg, R] set_window_title_cmd(
  title : String,
  on_done? : (String) -> Msg,
) -> @Ui.IssuedCmd[Msg, R] {
  match on_done {
    Some(f) =>
      @Ui.IssuedCmd::host_effect(kind="window_title", arg=title, on_done=fn(
        res,
      ) {
        Some(f(res))
      })
    Option::None => @Ui.IssuedCmd::host_effect(kind="window_title", arg=title)
  }
}

///|
/// Issue a `HostEffect` command asking the native host to write `text` to the system clipboard.
pub fn[Msg, R] copy_clipboard_cmd(
  text : String,
  on_done? : (String) -> Msg,
) -> @Ui.IssuedCmd[Msg, R] {
  match on_done {
    Some(f) =>
      @Ui.IssuedCmd::host_effect(kind="copy_clipboard", arg=text, on_done=fn(
        res,
      ) {
        Some(f(res))
      })
    Option::None => @Ui.IssuedCmd::host_effect(kind="copy_clipboard", arg=text)
  }
}

///|
/// Issue a `HostEffect` command asking the native host to focus the widget bound to `target`.
pub fn[Msg, R, N] focus_cmd(
  target : @Ui.ElemRef[N],
  on_done? : (Bool) -> Msg,
) -> @Ui.IssuedCmd[Msg, R] {
  match on_done {
    Some(f) =>
      @Ui.IssuedCmd::host_effect(kind="native_focus", target=target.name(), on_done=fn(
        res,
      ) {
        Some(f(res == "true"))
      })
    Option::None =>
      @Ui.IssuedCmd::host_effect(kind="native_focus", target=target.name())
  }
}

///|
/// Issue a `HostEffect` command asking the native host to blur the widget bound to `target`.
pub fn[Msg, R, N] blur_cmd(
  target : @Ui.ElemRef[N],
  on_done? : (Bool) -> Msg,
) -> @Ui.IssuedCmd[Msg, R] {
  match on_done {
    Some(f) =>
      @Ui.IssuedCmd::host_effect(kind="native_blur", target=target.name(), on_done=fn(
        res,
      ) {
        Some(f(res == "true"))
      })
    Option::None =>
      @Ui.IssuedCmd::host_effect(kind="native_blur", target=target.name())
  }
}
